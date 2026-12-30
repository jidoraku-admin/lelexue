import 'package:shared/core/core.dart';

/// 化学学科内计分（依据 docs/product/chemistry.md 第 2 节与 docs/product/chemistry-3star-draft.md）。
///
/// 规则：
/// - 1★ 识别、2★ 应用：正确率 ≥80% 且不少于 5 题。
/// - 3★ 迁移：同时满足
///   (a) 新语境作答正确率 ≥80% 且不少于 5 题；
///   (b) 间隔复习通过一次：2★ 达到后，间隔 [reviewInterval] 之后答对一道复习题。
///   间隔时长是学科参数，由配置传入，不写死在代码中。
/// - 同一 (knowledgePointId, level) 只在首次达到门槛时产生一条掌握草稿（经验只给一次）。
/// - 本类不发布事件，eventId 由发件箱在发布时生成（幂等键）。
class ChemistryScoring {
  ChemistryScoring({required this.userId, this.reviewInterval, this.onChanged});

  /// 进度变化后调用（作答、复习），供持久化层保存。构造与 [restore] 时不调用。
  final void Function()? onChanged;

  /// 掌握判定的最少题数。
  static const int minAttempts = 5;

  /// 掌握判定的正确率门槛，用整数比较避免浮点误差：correct * 5 >= attempts * 4 即 ≥80%。
  static const int accuracyNumerator = 4;
  static const int accuracyDenominator = 5;

  final UserId userId;

  /// 间隔复习的最短间隔（学科参数，由后台配置传入）。为空时 3★ 不启用。
  final Duration? reviewInterval;

  final Map<_Key, _Tally> _tallies = {};
  final Set<_Key> _mastered = {};
  final List<MasteryDraft> _pending = [];

  /// 每个知识点 2★ 达到的时间（UTC），用于安排间隔复习。
  final Map<String, DateTime> _twoStarAt = {};

  /// 已通过间隔复习的知识点。
  final Set<String> _reviewPassed = {};

  /// 每个知识点已作答过的 2★ 题目 id。复习题必须不在其中（总监决定 B）。
  final Map<String, Set<String>> _level2QuestionIds = {};

  /// 记录一次作答。返回本次是否使该 (知识点, 等级) 首次达到掌握门槛。
  ///
  /// 3★ 只接受新语境作答（[newContext] 为 true），否则抛出 ArgumentError。
  /// [questionId] 为题目 id；2★ 作答必须传入，用于保证复习题不是 2★ 用过的题。
  bool recordAnswer({
    required String knowledgePointId,
    required int level,
    required bool correct,
    required DateTime answeredAt,
    bool newContext = false,
    String? questionId,
  }) {
    final mastered = _recordAnswer(
      knowledgePointId: knowledgePointId,
      level: level,
      correct: correct,
      answeredAt: answeredAt,
      newContext: newContext,
      questionId: questionId,
    );
    onChanged?.call();
    return mastered;
  }

  /// 迁移题（3★ 新语境）同时算 2★ 的应用题（总监定）：同一首答对错再记进该点 2★。
  /// 2★ 题目 id 加后缀，不与复习题冲突；3★ 以外的作答不重复记。
  void recordAppliedToo({
    required String knowledgePointId,
    required int level,
    required bool correct,
    required DateTime answeredAt,
    required String questionId,
  }) {
    if (level != 3) return;
    recordAnswer(
      knowledgePointId: knowledgePointId,
      level: 2,
      correct: correct,
      answeredAt: answeredAt,
      questionId: '$questionId#applied',
    );
  }

  bool _recordAnswer({
    required String knowledgePointId,
    required int level,
    required bool correct,
    required DateTime answeredAt,
    required bool newContext,
    required String? questionId,
  }) {
    _validate(knowledgePointId, level);
    if (level == 3 && reviewInterval == null) return false;
    if (level == 3 && !newContext) {
      throw ArgumentError.value(newContext, 'newContext', '3★ 只统计新语境作答');
    }
    if (level == 2 && questionId != null) {
      _level2QuestionIds
          .putIfAbsent(knowledgePointId, () => {})
          .add(questionId);
    }
    final key = _Key(knowledgePointId, level);
    if (_mastered.contains(key)) return false;

    final tally = _tallies.putIfAbsent(key, _Tally.new);
    tally.add(correct);

    if (level == 3) {
      return _tryMaster3(knowledgePointId, answeredAt);
    }

    if (_meetsThreshold(tally)) {
      _mastered.add(key);
      _pending.add(
        MasteryDraft(
          userId: userId,
          subject: SubjectCode.chemistry,
          knowledgePointId: knowledgePointId,
          level: level,
          achievedAt: answeredAt.toUtc(),
        ),
      );
      if (level == 2) _twoStarAt[knowledgePointId] = answeredAt.toUtc();
      return true;
    }
    return false;
  }

  /// 记录一次间隔复习题的作答。
  ///
  /// 只有以下情况计为通过一次：2★ 已达到、距 2★ 达到不少于 [reviewInterval]、且答对。
  /// 过早作答或答错不计，之后可再次安排复习。返回本次是否使 3★ 首次达到门槛。
  bool recordReview({
    required String knowledgePointId,
    required bool correct,
    required DateTime answeredAt,
  }) {
    final mastered = _recordReview(knowledgePointId, correct, answeredAt);
    onChanged?.call();
    return mastered;
  }

  bool _recordReview(
    String knowledgePointId,
    bool correct,
    DateTime answeredAt,
  ) {
    _validate(knowledgePointId, 1);
    final interval = reviewInterval;
    if (interval == null) return false;
    final twoStar = _twoStarAt[knowledgePointId];
    if (twoStar == null) return false;
    if (_reviewPassed.contains(knowledgePointId)) return false;
    final utc = answeredAt.toUtc();
    if (utc.difference(twoStar) < interval) return false;
    if (!correct) return false;
    _reviewPassed.add(knowledgePointId);
    return _tryMaster3(knowledgePointId, utc);
  }

  /// 某知识点的某等级是否已达到掌握门槛（只读，供进度页显示）。
  bool isMastered(String knowledgePointId, int level) =>
      _mastered.contains(_Key(knowledgePointId, level));

  /// 某知识点 2★ 达到的时间（UTC）；未达到时为 null。只读，供安排复习。
  DateTime? twoStarAchievedAt(String knowledgePointId) =>
      _twoStarAt[knowledgePointId];

  /// 某知识点已作答过的 2★ 题目 id（只读副本）。
  Set<String> twoStarQuestionIds(String knowledgePointId) => Set.unmodifiable(
    _level2QuestionIds[knowledgePointId] ?? const <String>{},
  );

  /// 某知识点是否已通过一次间隔复习（只读）。
  bool isReviewPassed(String knowledgePointId) =>
      _reviewPassed.contains(knowledgePointId);

  /// 取出待发布的掌握草稿，取出后清空。发布方（数据平台，#92）负责分配 eventId 并投递。
  List<MasteryDraft> drainPendingMastery() {
    final out = List<MasteryDraft>.unmodifiable(_pending);
    _pending.clear();
    return out;
  }

  /// 进度快照（学科自定 JSON，带 version）。待发布草稿不在其中：事件由数据平台发件箱负责。
  Map<String, Object?> toJson() => {
    'version': 1,
    'tallies': [
      for (final e in _tallies.entries)
        {
          'kp': e.key.knowledgePointId,
          'level': e.key.level,
          'attempts': e.value.attempts,
          'correct': e.value.correct,
        },
    ],
    'mastered': [
      for (final k in _mastered) {'kp': k.knowledgePointId, 'level': k.level},
    ],
    'twoStarAt': {
      for (final e in _twoStarAt.entries) e.key: e.value.toIso8601String(),
    },
    'reviewPassed': _reviewPassed.toList(),
    'level2QuestionIds': {
      for (final e in _level2QuestionIds.entries) e.key: e.value.toList(),
    },
  };

  /// 旧粗编码 → 细分后新编码（C-IN-316，来自 assets kp-legacy-split.json，应用启动时装入）。
  /// 恢复旧进度时，旧编码已有的作答与掌握一次性继承给它的新编码（新编码自己没有记录时才继承），
  /// 已有的星和进度不丢；继承后新编码各自累计，不再回头读旧编码。
  static Map<String, List<String>> legacySplit = const {};

  /// 课 id → (旧编码, 新编码)：旧版整课已掌握的星级，新编码继承（kp-legacy-split.json 的 lessons）。
  static Map<String, (List<String>, List<String>)> legacyLessons = const {};

  /// 从快照恢复。内容不合法时抛 [FormatException]，且不改动当前状态（全部解析成功才替换）。
  void restore(Map<String, Object?> json) {
    try {
      if (json['version'] != 1) {
        throw const FormatException('unsupported version');
      }
      final tallies = <_Key, _Tally>{};
      for (final raw in json['tallies']! as List) {
        final m = raw as Map;
        final attempts = m['attempts'] as int;
        final correct = m['correct'] as int;
        if (attempts < 0 || correct < 0 || correct > attempts) {
          throw const FormatException('bad tally');
        }
        tallies[_restoredKey(m)] = _Tally()
          ..attempts = attempts
          ..correct = correct;
      }
      final mastered = {
        for (final raw in json['mastered']! as List) _restoredKey(raw as Map),
      };
      final twoStarAt = <String, DateTime>{
        for (final e in (json['twoStarAt']! as Map).entries)
          _checkedKp(e.key as String): DateTime.parse(e.value as String)
              .toUtc(),
      };
      final reviewPassed = {
        for (final kp in json['reviewPassed']! as List)
          _checkedKp(kp as String),
      };
      final ids = <String, Set<String>>{
        for (final e in (json['level2QuestionIds']! as Map).entries)
          _checkedKp(e.key as String): {
            for (final id in e.value as List) id as String,
          },
      };
      _inheritLegacy(tallies, mastered, twoStarAt, reviewPassed, ids);
      _tallies
        ..clear()
        ..addAll(tallies);
      _mastered
        ..clear()
        ..addAll(mastered);
      _twoStarAt
        ..clear()
        ..addAll(twoStarAt);
      _reviewPassed
        ..clear()
        ..addAll(reviewPassed);
      _level2QuestionIds
        ..clear()
        ..addAll(ids);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('invalid chemistry progress: $e');
    }
  }

  static void _inheritLegacy(
    Map<_Key, _Tally> tallies,
    Set<_Key> mastered,
    Map<String, DateTime> twoStarAt,
    Set<String> reviewPassed,
    Map<String, Set<String>> level2Ids,
  ) {
    // 课级：旧版整课某星级的旧点都已掌握，则新细点同星级都算掌握，课上的灯和星只升不降。
    for (final e in legacyLessons.entries) {
      final olds = e.value.$1;
      for (var level = 1; level <= 3; level++) {
        if (olds.isEmpty || !olds.every((o) => mastered.contains(_Key(o, level)))) continue;
        for (final n in e.value.$2) {
          final nk = _Key(n, level);
          if (mastered.contains(nk)) continue;
          tallies.putIfAbsent(
            nk,
            () => _Tally()
              ..attempts = minAttempts
              ..correct = minAttempts,
          );
          mastered.add(nk);
        }
      }
    }
    for (final e in legacySplit.entries) {
      final old = e.key;
      for (final child in e.value) {
        for (final k in tallies.keys.where((k) => k.knowledgePointId == old).toList()) {
          final ck = _Key(child, k.level);
          if (tallies.containsKey(ck) || mastered.contains(ck)) continue;
          final t = tallies[k]!;
          tallies[ck] = _Tally()
            ..attempts = t.attempts
            ..correct = t.correct;
        }
        for (final k in mastered.where((k) => k.knowledgePointId == old).toList()) {
          final ck = _Key(child, k.level);
          if (!tallies.containsKey(ck)) {
            final t = tallies[k];
            tallies[ck] = _Tally()
              ..attempts = t?.attempts ?? minAttempts
              ..correct = t?.correct ?? minAttempts;
          }
          mastered.add(ck);
        }
        if (twoStarAt.containsKey(old)) twoStarAt.putIfAbsent(child, () => twoStarAt[old]!);
        if (reviewPassed.contains(old)) reviewPassed.add(child);
        if (level2Ids.containsKey(old)) {
          level2Ids.putIfAbsent(child, () => {...level2Ids[old]!});
        }
      }
    }
  }

  static String _checkedKp(String kp) {
    _validate(kp, 1);
    return kp;
  }

  static _Key _restoredKey(Map m) {
    final kp = m['kp'] as String;
    final level = m['level'] as int;
    _validate(kp, level);
    return _Key(kp, level);
  }

  bool _tryMaster3(String knowledgePointId, DateTime at) {
    final key = _Key(knowledgePointId, 3);
    if (_mastered.contains(key)) return false;
    if (!_reviewPassed.contains(knowledgePointId)) return false;
    final tally = _tallies[key];
    if (tally == null || !_meetsThreshold(tally)) return false;
    _mastered.add(key);
    _pending.add(
      MasteryDraft(
        userId: userId,
        subject: SubjectCode.chemistry,
        knowledgePointId: knowledgePointId,
        level: 3,
        achievedAt: at.toUtc(),
      ),
    );
    return true;
  }

  static bool _meetsThreshold(_Tally t) =>
      t.attempts >= minAttempts &&
      t.correct * accuracyDenominator >= t.attempts * accuracyNumerator;

  static void _validate(String knowledgePointId, int level) {
    if (!_knowledgePointIdPattern.hasMatch(knowledgePointId)) {
      throw ArgumentError.value(
        knowledgePointId,
        'knowledgePointId',
        '须符合 chemistry.g<grade>.v<volume>.u<unit>.k<seq> 格式',
      );
    }
    if (level < 1) {
      throw ArgumentError.value(level, 'level', 'must be at least 1');
    }
  }

  static final RegExp _knowledgePointIdPattern = RegExp(
    r'^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$',
  );
}

/// 掌握草稿：与 MasteryChanged v1 对应，缺 eventId（由发件箱生成）。
class MasteryDraft {
  const MasteryDraft({
    required this.userId,
    required this.subject,
    required this.knowledgePointId,
    required this.level,
    required this.achievedAt,
  });

  final UserId userId;
  final SubjectCode subject;
  final String knowledgePointId;
  final int level;

  /// UTC 时间。
  final DateTime achievedAt;
}

class _Key {
  const _Key(this.knowledgePointId, this.level);

  final String knowledgePointId;
  final int level;

  @override
  bool operator ==(Object other) =>
      other is _Key &&
      other.knowledgePointId == knowledgePointId &&
      other.level == level;

  @override
  int get hashCode => Object.hash(knowledgePointId, level);
}

class _Tally {
  int attempts = 0;
  int correct = 0;

  void add(bool isCorrect) {
    attempts++;
    if (isCorrect) correct++;
  }
}
