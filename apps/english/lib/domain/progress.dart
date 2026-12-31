import 'combo_dedupe.dart';
import 'content_entry.dart' show kKnowledgeCodePattern;
import 'item_result.dart';
import 'kp_codes.dart';
import 'level_run.dart';
import 'mastery.dart';
import 'mastery_rules.dart';
import 'spaced_review.dart';
import 'star_rating.dart';
import 'xp.dart';
import 'unit.dart';

/// 一次逐题作答记录（首次作答），带知识点编码，供掌握记录使用。
class QuestionAttempt {
  const QuestionAttempt({
    required this.questionId,
    required this.knowledgePointId,
    required this.levelId,
    required this.correct,
    required this.answeredAt,
    this.itemType,
    this.hintUsed = false,
  });

  final String questionId;
  final String knowledgePointId;
  final String levelId;
  final bool correct;
  final DateTime answeredAt;

  /// 题型（Stage 名称，如 use）。旧记录没有该字段，为 null。
  final String? itemType;

  /// 首次作答时是否用过提示（旧记录为 false）。
  final bool hintUsed;

  Map<String, dynamic> toJson() => {
    'questionId': questionId,
    'knowledgePointId': knowledgePointId,
    'levelId': levelId,
    'correct': correct,
    'answeredAt': answeredAt.toUtc().toIso8601String(),
    if (itemType != null) 'itemType': itemType,
    if (hintUsed) 'hintUsed': true,
  };

  factory QuestionAttempt.fromJson(Map<String, dynamic> json) =>
      QuestionAttempt(
        questionId: json['questionId'] as String,
        knowledgePointId: json['knowledgePointId'] as String,
        levelId: json['levelId'] as String,
        correct: json['correct'] as bool,
        answeredAt: DateTime.parse(json['answeredAt'] as String),
        itemType: json['itemType'] as String?,
        hintUsed: json['hintUsed'] == true,
      );
}

/// 学习进度（纯领域规则，不依赖存储）。
class Progress {
  Progress({
    Map<String, int>? stars,
    List<String>? remediation,
    List<String>? missed,
    List<QuestionAttempt>? attempts,
    List<QuestionAttempt>? attemptsV1,
    List<String>? masteredV1,
    List<ReviewSchedule>? reviewsV1,
    List<MasteryAchievement>? pendingAchievements,
    List<String>? mastered,
    List<DateTime>? acceptanceAttempts,
    List<String>? acceptanceRemediation,
    List<ReviewSchedule>? reviews,
    List<String>? lastReviewIds,
    List<int>? learned,
    List<int>? challenged,
    List<String>? tried,
    this.acceptancePassed = false,
    int? xp,
    this.bossAttempts = 0,
    this.bossPassAttempts = 0,
    this.remediationCleared = false,
    this.remedialComeback = false,
  }) : xp = xp ?? 0,
       acceptanceAttempts = acceptanceAttempts ?? [],
       acceptanceRemediation = acceptanceRemediation ?? [],
       stars = stars ?? {},
       remediation = remediation ?? [],
       missed = missed ?? [],
       attempts = attempts ?? [],
       attemptsV1 = attemptsV1 ?? [],
       masteredV1 = masteredV1 ?? [],
       reviewsV1 = reviewsV1 ?? [],
       pendingAchievements = pendingAchievements ?? [],
       mastered = mastered ?? [],
       reviews = reviews ?? [],
       lastReviewIds = lastReviewIds ?? [],
       learned = learned ?? [],
       challenged = challenged ?? [],
       tried = tried ?? [];

  /// 玩过但首答正确率不到 80% 的步骤关卡 id（EN-T-804：不给星，课卡标「还需再练」；
  /// 之后拿到星就不再算）。只在本地，不含个人信息。
  final List<String> tried;

  void markTried(String levelId) {
    if (!tried.contains(levelId)) tried.add(levelId);
  }

  /// 还需再练：玩过、但至今没拿到星的步骤。
  bool needsRetry(String levelId) =>
      tried.contains(levelId) && (stars[levelId] ?? 0) == 0;

  /// 已完成「学习关」的课号（EN-T-244，只记课号，不记个人信息）。
  final List<int> learned;

  bool hasLearned(int lessonNumber) => learned.contains(lessonNumber);

  /// 记录某课学习关已完成（重复记录无影响）。
  void markLearned(int lessonNumber) {
    if (!learned.contains(lessonNumber)) learned.add(lessonNumber);
  }

  /// 已通关「对话闯关」的课号（EN-T-247，只记课号）。
  final List<int> challenged;

  bool hasChallenged(int lessonNumber) => challenged.contains(lessonNumber);

  /// 记录某课对话闯关已通关（重复记录无影响）。
  void markChallenged(int lessonNumber) {
    if (!challenged.contains(lessonNumber)) challenged.add(lessonNumber);
  }

  /// 间隔复习排程，每个知识点至多一条（features §4）。首次达到 2★ 时登记，复习关结算时更新。
  final List<ReviewSchedule> reviews;

  /// 上一次复习关的题目 id 组合（WBS 10.3）：连续两次复习不出现完全相同的组合。
  final List<String> lastReviewIds;

  /// 关卡 id → 历史最高星级（0 表示未通过）。
  final Map<String, int> stars;

  /// Boss 失败后待补救的题目 id。非空时出现补救关，且 Boss 暂不可挑战。
  final List<String> remediation;

  /// 学过程中答错、尚未复习通过的题目 id，供复习关使用（v0.16 §2.2）。
  final List<String> missed;

  /// 带知识点编码的逐题首次作答记录（按时间追加）。
  final List<QuestionAttempt> attempts;

  /// 按 v1 知识点编码（english.g3.v1.uNN.kNNN）记的首答（EN-T-802，与旧 pep 号的 [attempts] 并行双写，
  /// 全部页面切到 v1 后旧号停写）。掌握上传、复习登记以 v1 为准；旧号只给现有界面用。
  final List<QuestionAttempt> attemptsV1;

  /// v1 点已达到的掌握（key 同 [mastered]）。
  final List<String> masteredV1;

  /// v1 点的间隔复习排程，每点至多一条。界面切到 v1 之前不展示，避免同一个词排两次。
  final List<ReviewSchedule> reviewsV1;

  /// 已首次达到的掌握规则，键为 `knowledgePointId#level`。
  final List<String> mastered;

  /// 单元验收的开始时间（按时间追加），供每日次数与两次间隔检查（features §3）。
  final List<DateTime> acceptanceAttempts;

  /// 验收未通过后安排的补救题目 id。非空时不可再次验收，直到补救全部完成（features §3）。
  final List<String> acceptanceRemediation;

  /// 本单元是否已通过单元验收（分数率 ≥ 90%）。通过后解锁下一单元首关（#25 2026-12-01 中事决定 A）。
  /// 只影响下一单元的入口，不改变本单元的星级解锁规则（[isUnlocked]）。
  bool acceptancePassed;

  /// 本单元 Boss 已挑战次数（含通过那次），供徽章判定（14.3）。
  int bossAttempts;

  /// 首次通过 Boss 时已用的挑战次数；0 表示尚未记录到通过。
  int bossPassAttempts;

  /// 是否通过过补救关（弱点关）。
  bool remediationCleared;

  /// 首次通过 Boss 时此前已通过补救关（补救后逆袭）。
  bool remedialComeback;

  /// 记录一次 Boss 挑战结果；首次通过时固定挑战次数与是否补救后逆袭。
  void recordBossRun({required bool passed}) {
    bossAttempts++;
    if (passed && bossPassAttempts == 0) {
      bossPassAttempts = bossAttempts;
      remedialComeback = remediationCleared;
    }
  }

  /// 英语经验（本地，首次达到 2★ 时获得，见 xp.dart）。
  int xp;

  /// 已达到但尚未交给数据平台的掌握结果（本地待发布队列，不含 userId 与 eventId）。
  final List<MasteryAchievement> pendingAchievements;

  static const remediationId = 'remediation-1';
  static const reviewId = 'review-1';
  static const maxMissed = 30;

  bool isPassed(String levelId) => (stars[levelId] ?? 0) > 0;

  void record(String levelId, int starCount) {
    final best = stars[levelId] ?? 0;
    if (starCount > best) stars[levelId] = starCount;
  }

  /// 记录玩法（词卡拖拼、点词成句、对话摆演、消除配对）里每个词/句的首答（EN-T-802）。
  /// 词句按 [codes] 归到知识点；每个词句在每个玩法关只记第一次，之后重玩不改（「首答」）。
  /// 记完立刻按掌握规则判一次，新达到 2★ 的点登记 1/3/7/15 天复习。返回记下的条数。
  int recordGameItems(
    List<ItemResult> items,
    KpCodes codes, {
    required String unitNo,
    required String levelId,
    required DateTime now,
  }) {
    final seen = {for (final a in attemptsV1) a.questionId};
    var added = 0;
    for (final it in items) {
      final kp = codes.codeOf(it.text, unit: unitNo);
      if (kp == null) continue;
      final id = 'game:$levelId:${it.text}';
      if (!seen.add(id)) continue;
      attemptsV1.add(
        QuestionAttempt(
          questionId: id,
          knowledgePointId: kp,
          levelId: levelId,
          correct: it.firstTry,
          answeredAt: now,
          itemType: Stage.use.name,
        ),
      );
      added++;
    }
    if (added > 0) applyMastery(now);
    return added;
  }

  /// 记录页面内练习（字母页等）的首答：每个 [itemId] 只记第一次，记完按掌握规则判一次。
  bool recordPageItem(
    String itemId,
    String knowledgePointV1,
    bool correct,
    DateTime now, {
    String levelId = 'page',
  }) {
    final id = 'page:$itemId';
    if (attemptsV1.any((a) => a.questionId == id)) return false;
    attemptsV1.add(
      QuestionAttempt(
        questionId: id,
        knowledgePointId: knowledgePointV1,
        levelId: levelId,
        correct: correct,
        answeredAt: now,
        itemType: Stage.use.name,
      ),
    );
    applyMastery(now);
    return true;
  }

  /// 记录一关的首次作答；未标注知识点的题目不记录。
  void recordAttempts(
    String levelId,
    Iterable<FirstAnswer> answers,
    DateTime answeredAt,
  ) {
    for (final a in answers) {
      // v1 编码（题库逐题标注，可多个）：每个点各记一次首答。
      for (final v1 in a.question.knowledgePointIdsV1) {
        attemptsV1.add(
          QuestionAttempt(
            questionId: a.question.id,
            knowledgePointId: v1,
            levelId: levelId,
            correct: a.correct,
            answeredAt: answeredAt,
            itemType: a.stage.name,
            hintUsed: a.hintUsed,
          ),
        );
      }
      final kp = a.question.knowledgePointId;
      if (kp == null) continue;
      attempts.add(
        QuestionAttempt(
          questionId: a.question.id,
          knowledgePointId: kp,
          levelId: levelId,
          correct: a.correct,
          answeredAt: answeredAt,
          itemType: a.stage.name,
          hintUsed: a.hintUsed,
        ),
      );
    }
  }

  /// 已达到 2★ 的知识点数（等级依据，见 xp.dart）。
  int get twoStarCount =>
      mastered.where((k) => k.endsWith('#$xpMasteryLevel')).toSet().length;

  /// 按英语掌握规则判定，新达到的结果加入待发布队列；已达到的不重复加入。
  void applyMastery(
    DateTime now, {
    List<MasteryRule> rules = englishMasteryRules,
  }) {
    _applyMasteryV1(now, rules);
    final found = evaluateMastery(
      attempts: attempts,
      rules: rules,
      alreadyMastered: mastered.toSet(),
      now: now,
    );
    for (final m in found) {
      // 星级发布门（WBS 10.4）：用过提示的题不计入 2★，剔除后仍须达标才发布。
      if (m.level == 2 && !appliedWithoutHint(m.knowledgePointId, attempts)) {
        continue;
      }
      mastered.add(m.key);
      // 上传只用 v1 编码：旧 pep 号不进上传队列（服务端只认 v1 格式）。
      if (kKnowledgeCodePattern.hasMatch(m.knowledgePointId)) {
        pendingAchievements.add(m);
      }
      if (m.level == xpMasteryLevel) xp += xpPerMastery;
      if (m.level == 2 && !_hasReview(m.knowledgePointId)) {
        reviews.add(
          ReviewSchedule.afterFirstTwoStar(
            knowledgePointId: m.knowledgePointId,
            masteredOn: now,
          ),
        );
      }
    }
  }

  /// v1 点的掌握判定（规则同 [applyMastery]）：新达到的进待上传队列，2★ 登记 [reviewsV1]。不加经验（经验只算一次，仍走旧号）。
  void _applyMasteryV1(DateTime now, List<MasteryRule> rules) {
    final found = evaluateMastery(
      attempts: attemptsV1,
      rules: rules,
      alreadyMastered: masteredV1.toSet(),
      now: now,
    );
    for (final m in found) {
      if (m.level == 2 && !appliedWithoutHint(m.knowledgePointId, attemptsV1)) {
        continue;
      }
      masteredV1.add(m.key);
      pendingAchievements.add(m);
      if (m.level == 2 &&
          !reviewsV1.any((r) => r.knowledgePointId == m.knowledgePointId)) {
        reviewsV1.add(
          ReviewSchedule.afterFirstTwoStar(
            knowledgePointId: m.knowledgePointId,
            masteredOn: now,
          ),
        );
      }
    }
  }

  bool _hasReview(String knowledgePointId) =>
      reviews.any((r) => r.knowledgePointId == knowledgePointId);

  /// 复习关结算：按知识点汇总本次首次作答，更新已有排程（≥ 80% 进入下一间隔，否则重置）。
  /// 没有排程的知识点（尚未 2★）不登记，只在 [applyMastery] 中登记。
  void applyReviewRun(List<FirstAnswer> answers, DateTime today) {
    final byKp = <String, (int, int)>{};
    for (final a in answers) {
      final kp = a.question.knowledgePointId;
      if (kp == null) continue;
      final (correct, total) = byKp[kp] ?? (0, 0);
      byKp[kp] = (correct + (a.correct ? 1 : 0), total + 1);
    }
    for (var i = 0; i < reviews.length; i++) {
      final s = reviews[i];
      final result = byKp[s.knowledgePointId];
      if (result == null) continue;
      reviews[i] = s.review(correct: result.$1, total: result.$2, today: today);
    }
  }

  /// 记录一次挑战中答错的题目（去重，超出上限时丢弃最早的）。
  void addMissed(Iterable<String> ids) {
    for (final id in ids) {
      if (!missed.contains(id)) missed.add(id);
    }
    while (missed.length > maxMissed) {
      missed.removeAt(0);
    }
  }

  /// 复习关中答对的题目从错题本移除。
  void clearMissed(Iterable<String> ids) => missed.removeWhere(ids.contains);

  /// 按顺序生成当前路径：基础关卡，Boss 前可能插入补救关，Boss 后是复习关。
  List<Level> path(Unit unit) {
    final index = unit.questionIndex;
    final result = <Level>[];
    for (final level in unit.levels) {
      if (level.isBoss && remediation.isNotEmpty) {
        result.add(
          Level(
            id: remediationId,
            stage: Stage.remediation,
            title: '补一补',
            questions: [
              for (final id in remediation)
                if (index[id] != null) index[id]!,
            ],
            passRate: 1.0,
          ),
        );
      }
      result.add(level);
      if (level.isBoss) {
        result.add(
          Level(
            id: reviewId,
            stage: Stage.review,
            title: '复习关',
            questions: _reviewQuestions(unit),
            passRate: 0.6,
          ),
        );
      }
    }
    return result;
  }

  /// 复习题：优先取错题；没有错题时，按间隔抽取单元词汇保持记忆。
  List<Question> _reviewQuestions(Unit unit) {
    final index = unit.questionIndex;
    final fromMissed = [
      for (final id in missed)
        if (index[id] != null) index[id]!,
    ];
    // 错题不足 6 题时用单元词汇补满（只有 1 个错题就答 1 题给 3 星，复习成了摆设）。
    const reviewSize = 6;
    if (fromMissed.length >= reviewSize) return fromMissed;
    final words = unit.levels
        .where((l) => l.stage == Stage.word)
        .expand((l) => l.questions)
        .toList();
    if (words.isEmpty) return const [];
    final step = words.length / 6;
    List<Question> pick(int shift) => [
      for (var k = 0; k < 6 && (k * step).floor() < words.length; k++)
        words[((k * step).floor() + shift) % words.length],
    ];
    // 与上一次复习组合完全相同时，整体后移一位再抽（WBS 10.3）。
    var picked = pick(0);
    for (
      var s = 1;
      s < words.length && isSameCombo(picked.map((q) => q.id), lastReviewIds);
      s++
    ) {
      picked = pick(s);
    }
    if (fromMissed.isEmpty) return picked;
    final have = {for (final q in fromMissed) q.id};
    return [
      ...fromMissed,
      ...picked
          .where((q) => have.add(q.id))
          .take(reviewSize - fromMissed.length),
    ];
  }

  /// 记录一次单元验收开始。
  void recordAcceptance(DateTime at) => acceptanceAttempts.add(at);

  /// 是否有未完成的验收补救。
  bool get remediationPending => acceptanceRemediation.isNotEmpty;

  /// 验收未通过时安排补救题目（覆盖之前的安排）。
  void startAcceptanceRemediation(Iterable<String> ids) {
    acceptanceRemediation
      ..clear()
      ..addAll(ids);
  }

  /// 补救全部完成后解除验收锁定。
  void finishAcceptanceRemediation() => acceptanceRemediation.clear();

  /// 验收通过：记录本单元已通过，供下一单元首关解锁。
  void markAcceptancePassed() => acceptancePassed = true;

  /// 关卡是否可挑战：第一关总是可以；其余需要前一关通过。
  bool isUnlocked(List<Level> path, int position) {
    if (position == 0) return true;
    final prev = path[position - 1];
    if (!isPassed(prev.id)) return false;
    final level = path[position];
    if (level.isBoss && remediation.isNotEmpty) return false;
    return true;
  }

  Map<String, dynamic> toJson() => {
    'stars': stars,
    'remediation': remediation,
    'missed': missed,
    'attempts': [for (final a in attempts) a.toJson()],
    if (attemptsV1.isNotEmpty)
      'attemptsV1': [for (final a in attemptsV1) a.toJson()],
    if (masteredV1.isNotEmpty) 'masteredV1': masteredV1,
    if (reviewsV1.isNotEmpty)
      'reviewsV1': [for (final r in reviewsV1) r.toJson()],
    'mastered': mastered,
    'acceptanceAttempts': [
      for (final t in acceptanceAttempts) t.toUtc().toIso8601String(),
    ],
    'acceptanceRemediation': acceptanceRemediation,
    'acceptancePassed': acceptancePassed,
    'xp': xp,
    'bossAttempts': bossAttempts,
    'bossPassAttempts': bossPassAttempts,
    'remediationCleared': remediationCleared,
    'remedialComeback': remedialComeback,
    'pendingAchievements': [for (final m in pendingAchievements) m.toJson()],
    'reviews': [for (final r in reviews) r.toJson()],
    'lastReviewIds': lastReviewIds,
    if (learned.isNotEmpty) 'learned': learned,
    if (challenged.isNotEmpty) 'challenged': challenged,
    if (tried.isNotEmpty) 'tried': tried,
  };

  factory Progress.fromJson(Map<String, dynamic> json) => Progress(
    stars: (json['stars'] as Map?)?.map(
      (k, v) => MapEntry(k as String, v as int),
    ),
    remediation: (json['remediation'] as List?)?.cast<String>(),
    missed: (json['missed'] as List?)?.cast<String>(),
    attempts: [
      for (final a in (json['attempts'] as List?) ?? const [])
        QuestionAttempt.fromJson(a as Map<String, dynamic>),
    ],
    attemptsV1: [
      for (final a in (json['attemptsV1'] as List?) ?? const [])
        QuestionAttempt.fromJson(a as Map<String, dynamic>),
    ],
    masteredV1: (json['masteredV1'] as List?)?.cast<String>(),
    reviewsV1: [
      for (final r in (json['reviewsV1'] as List?) ?? const [])
        ReviewSchedule.fromJson(r as Map<String, dynamic>),
    ],
    mastered: (json['mastered'] as List?)?.cast<String>(),
    acceptanceAttempts: [
      for (final t in (json['acceptanceAttempts'] as List?) ?? const [])
        DateTime.parse(t as String),
    ],
    acceptanceRemediation: (json['acceptanceRemediation'] as List?)
        ?.cast<String>(),
    acceptancePassed: json['acceptancePassed'] as bool? ?? false,
    xp: json['xp'] as int?,
    bossAttempts: json['bossAttempts'] as int? ?? 0,
    bossPassAttempts: json['bossPassAttempts'] as int? ?? 0,
    remediationCleared: json['remediationCleared'] as bool? ?? false,
    remedialComeback: json['remedialComeback'] as bool? ?? false,
    // 旧进度里排队等上传的 pep 号成就服务端不认，读入时丢掉（掌握本身 [mastered] 保留）。
    pendingAchievements: [
      for (final m in (json['pendingAchievements'] as List?) ?? const [])
        MasteryAchievement.fromJson(m as Map<String, dynamic>),
    ].where((m) => kKnowledgeCodePattern.hasMatch(m.knowledgePointId)).toList(),
    reviews: [
      for (final r in (json['reviews'] as List?) ?? const [])
        ReviewSchedule.fromJson(r as Map<String, dynamic>),
    ],
    lastReviewIds: (json['lastReviewIds'] as List?)?.cast<String>(),
    learned: (json['learned'] as List?)?.cast<int>(),
    challenged: (json['challenged'] as List?)?.cast<int>(),
    tried: (json['tried'] as List?)?.cast<String>(),
  );
}
