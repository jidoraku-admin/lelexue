/// 成绩与草稿的本机存储（S-82-a）。沿用 ProgressStorage，键 `<subject>.<user>.exam.<scope>`。
/// 不新增上传：服务端实现位 [ExamResultSink] 留空（unit-exam.md 第 6 节）。
library exam_history;

import 'dart:convert';

import '../core/core.dart';
import '../progress/progress_store.dart';
import 'exam_models.dart';
import 'exam_scorer.dart';

class ExamAttempt {
  const ExamAttempt({
    required this.seed,
    required this.takenAt,
    required this.score,
    required this.questionIds,
    required this.kp,
    this.part = 0,
    this.partCount = 1,
  });
  final int seed;

  /// 分部分考的单元：第 part+1 部分，共 partCount 部分。
  final int part, partCount;

  /// ISO-8601 字符串，由调用方给（本库不读时钟）。
  final String takenAt;
  final int score;
  final List<String> questionIds;

  /// kpId → [答对数, 题数, 是否掌握(0/1)]
  final Map<String, List<int>> kp;

  factory ExamAttempt.fromResult({
    required int seed,
    required String takenAt,
    required ExamPaper paper,
    required ExamResult result,
  }) =>
      ExamAttempt(
        part: paper.part,
        partCount: paper.partCount,
        seed: seed,
        takenAt: takenAt,
        score: result.score,
        questionIds: [for (final q in paper.questions) q.id],
        kp: {
          for (final k in result.perKp)
            k.kpId: [k.correct, k.total, k.mastered ? 1 : 0],
        },
      );

  Set<String> get unmasteredKpIds => {
        for (final e in kp.entries)
          if (e.value[2] == 0) e.key,
      };

  Map<String, dynamic> toJson() => {
        'seed': seed,
        'takenAt': takenAt,
        'score': score,
        'questionIds': questionIds,
        'kp': kp,
        if (partCount > 1) ...{'part': part, 'partCount': partCount},
      };

  factory ExamAttempt.fromJson(Map<String, dynamic> j) => ExamAttempt(
        seed: j['seed'] as int,
        takenAt: j['takenAt'] as String,
        score: j['score'] as int,
        questionIds: List<String>.from(j['questionIds'] as List),
        kp: {
          for (final e in (j['kp'] as Map).entries)
            e.key as String: List<int>.from(e.value as List),
        },
        part: (j['part'] as int?) ?? 0,
        partCount: (j['partCount'] as int?) ?? 1,
      );
}

/// 未交卷的草稿。
class ExamDraft {
  const ExamDraft({
    required this.seed,
    required this.answers,
    this.index = 0,
    this.onlyKpIds,
    this.part = 0,
  });

  /// 分部分考的单元：草稿属于第几部分（从 0 起）。
  final int part;
  final int seed;
  final Map<String, List<String>> answers;
  final int index;
  final List<String>? onlyKpIds;

  /// 「只考没掌握的」重考时保存本次限定的知识点（null 表示全范围）。
  Map<String, dynamic> toJson() => {
        'seed': seed,
        'answers': answers,
        'index': index,
        if (onlyKpIds != null) 'only': onlyKpIds,
        if (part > 0) 'part': part,
      };

  factory ExamDraft.fromJson(Map<String, dynamic> j) => ExamDraft(
        seed: j['seed'] as int,
        answers: {
          for (final e in (j['answers'] as Map).entries)
            e.key as String: List<String>.from(e.value as List),
        },
        index: (j['index'] as int?) ?? 0,
        part: (j['part'] as int?) ?? 0,
        onlyKpIds:
            j['only'] == null ? null : List<String>.from(j['only'] as List),
      );
}

class ExamHistory {
  const ExamHistory({this.attempts = const [], this.draft});
  final List<ExamAttempt> attempts;
  final ExamDraft? draft;

  ExamAttempt? get latest => attempts.isEmpty ? null : attempts.last;

  /// 以前考到过的知识点（所有保留的成绩）。
  Set<String> get seenKpIds => {for (final a in attempts) ...a.kp.keys};

  /// 分上、下次考的单元：各部分最近一次成绩合成的单元成绩；没考满所有部分为 null。
  /// 不分部分的单元返回最近一次成绩。
  int? get combinedScore {
    final last = latest;
    if (last == null) return null;
    if (last.partCount <= 1) return last.score;
    final byPart = <int, int>{};
    for (final a in attempts.reversed) {
      if (a.partCount == last.partCount)
        byPart.putIfAbsent(a.part, () => a.score);
    }
    return combinePartScores([
      for (var i = 0; i < last.partCount; i++) byPart[i],
    ]);
  }

  /// 最近 [n] 次出过的题 id。
  Set<String> recentQuestionIds(int n) => {
        for (final a in attempts.reversed.take(n)) ...a.questionIds,
      };
}

/// 服务端实现位（本期为空）：接入前须真人确认并法务复核。
abstract interface class ExamResultSink {
  Future<void> submit(ExamScope scope, ExamAttempt attempt);
}

class NoopExamResultSink implements ExamResultSink {
  const NoopExamResultSink();
  @override
  Future<void> submit(ExamScope scope, ExamAttempt attempt) async {}
}

class ExamHistoryStore {
  ExamHistoryStore({
    required this.storage,
    required this.subject,
    required this.userId,
    this.sink = const NoopExamResultSink(),
    this.keepAttempts = 10,
    this.bookId,
  });

  final ProgressStorage storage;
  final SubjectCode subject;
  final UserId userId;
  final ExamResultSink sink;
  final int keepAttempts;

  /// 册标识（[ExamSpec.bookId]）。给了就按册隔离成绩，换册、换版本不串；不给沿用旧键。
  final String? bookId;

  ProgressKey _key(ExamScope s) =>
      ProgressKey(subject: subject, userId: userId, scope: bookId == null ? 'exam.${s.id}' : 'exam.$bookId.${s.id}');

  Future<ExamHistory> load(ExamScope scope) async {
    final raw = await storage.read(_key(scope));
    if (raw == null) return const ExamHistory();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return ExamHistory(
        attempts: [
          for (final a in (j['attempts'] as List? ?? const []))
            ExamAttempt.fromJson(a as Map<String, dynamic>),
        ],
        draft: j['draft'] == null
            ? null
            : ExamDraft.fromJson(j['draft'] as Map<String, dynamic>),
      );
    } on Object {
      return const ExamHistory(); // 损坏的记录当作没有，不让考试打不开
    }
  }

  Future<void> _save(ExamScope s, ExamHistory h) => storage.write(
        _key(s),
        jsonEncode({
          'attempts': [for (final a in h.attempts) a.toJson()],
          if (h.draft != null) 'draft': h.draft!.toJson(),
        }),
      );

  Future<void> saveDraft(ExamScope scope, ExamDraft draft) async {
    final h = await load(scope);
    await _save(scope, ExamHistory(attempts: h.attempts, draft: draft));
  }

  /// 交卷：记入成绩、清草稿，只留最近 [keepAttempts] 次；再交给 sink（失败不影响本机记录）。
  Future<void> saveAttempt(ExamScope scope, ExamAttempt attempt) async {
    final h = await load(scope);
    final all = [...h.attempts, attempt];
    final kept = all.length > keepAttempts
        ? all.sublist(all.length - keepAttempts)
        : all;
    await _save(scope, ExamHistory(attempts: kept));
    try {
      await sink.submit(scope, attempt);
    } on Object {
      // 服务端不可用时本机成绩仍然有效。
    }
  }

  /// 跨设备取回：把服务端来的成绩并入本机（按考试时间去重，保留最近 [keepAttempts] 次），草稿原样保留。
  /// 不触发 sink。返回合并后的成绩是否与原来不同。
  Future<bool> mergeAttempts(ExamScope scope, List<ExamAttempt> remote) async {
    final h = await load(scope);
    final byTime = <String, ExamAttempt>{for (final a in remote) a.takenAt: a};
    for (final a in h.attempts) {
      byTime[a.takenAt] = a; // 同一次考试以本机的为准（带完整题号）
    }
    final all = byTime.values.toList()..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    final kept = all.length > keepAttempts ? all.sublist(all.length - keepAttempts) : all;
    if (kept.length == h.attempts.length && kept.every((a) => h.attempts.any((b) => b.takenAt == a.takenAt))) {
      return false;
    }
    await _save(scope, ExamHistory(attempts: kept, draft: h.draft));
    return true;
  }

  Future<void> clearDraft(ExamScope scope) async {
    final h = await load(scope);
    await _save(scope, ExamHistory(attempts: h.attempts));
  }

  /// 组卷用：[scopes] 以前考到过的知识点并集（识记、了解点优先抽没考过的）。
  Future<Set<String>> seenKpIds(List<ExamScope> scopes) async {
    final out = <String>{};
    for (final s in scopes) {
      out.addAll((await load(s)).seenKpIds);
    }
    return out;
  }

  /// 组卷用：[scopes] 各自最近一次里没掌握的知识点并集（错过的优先抽）。
  Future<Set<String>> wrongKpIds(List<ExamScope> scopes) async {
    final out = <String>{};
    for (final s in scopes) {
      out.addAll((await load(s)).latest?.unmasteredKpIds ?? const {});
    }
    return out;
  }
}
