/// 考试成绩与草稿的本机存储（S-82-a）。
///
/// 沿用 [ProgressStorage]，键 `ProgressKey(scope: 'exam.<unit-id|midterm|final>')`；
/// 只留最近 10 次。成绩不上传、不进 MasteryChanged（unit-exam.md 第 6 节）。
library exam_history_store;

import 'dart:convert';

import '../core/core.dart';
import '../progress/progress_store.dart';

const int kExamHistoryLimit = 10;

/// 一次交卷记录。
class ExamRecord {
  const ExamRecord({
    required this.seed,
    required this.at,
    required this.score,
    required this.kpRates,
    required this.questionIds,
  });

  final int seed;
  final DateTime at;
  final int score;

  /// 知识点 → 得分率（0~1）。
  final Map<String, double> kpRates;
  final List<String> questionIds;

  Map<String, Object?> toJson() => {
        'seed': seed,
        'at': at.millisecondsSinceEpoch,
        'score': score,
        'kpRates': kpRates,
        'questionIds': questionIds,
      };

  static ExamRecord fromJson(Map<String, dynamic> j) => ExamRecord(
        seed: j['seed'] as int,
        at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
        score: j['score'] as int,
        kpRates: {
          for (final e in (j['kpRates'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble(),
        },
        questionIds: [for (final x in j['questionIds'] as List) x as String],
      );

  /// 得分率低于 [threshold] 的知识点（「错过的知识点」）。
  List<String> missedKpIds({double threshold = 0.8}) => [
        for (final e in kpRates.entries)
          if (e.value < threshold) e.key,
      ];
}

/// 未交卷草稿：中途退出后可继续。
class ExamDraft {
  const ExamDraft({
    required this.seed,
    required this.questionIds,
    required this.answers,
    required this.currentIndex,
    required this.startedAt,
  });

  final int seed;
  final List<String> questionIds;
  final Map<String, String> answers;
  final int currentIndex;
  final DateTime startedAt;

  Map<String, Object?> toJson() => {
        'seed': seed,
        'questionIds': questionIds,
        'answers': answers,
        'currentIndex': currentIndex,
        'startedAt': startedAt.millisecondsSinceEpoch,
      };

  static ExamDraft fromJson(Map<String, dynamic> j) => ExamDraft(
        seed: j['seed'] as int,
        questionIds: [for (final x in j['questionIds'] as List) x as String],
        answers: {
          for (final e in (j['answers'] as Map<String, dynamic>).entries) e.key: e.value as String,
        },
        currentIndex: j['currentIndex'] as int,
        startedAt: DateTime.fromMillisecondsSinceEpoch(j['startedAt'] as int),
      );
}

/// 成绩去向接口。本机实现 [LocalExamResultSink]；服务端实现位 [RemoteExamResultSink] 为空。
/// 接服务端须先真人确认并法务复核，且新增事件 `exam.completed`（本期不实现）。
abstract interface class ExamResultSink {
  /// 新到旧。
  Future<List<ExamRecord>> records();
  Future<void> addRecord(ExamRecord record);
  Future<ExamDraft?> draft();
  Future<void> saveDraft(ExamDraft draft);
  Future<void> clearDraft();
}

/// 服务端实现位：什么都不做，也不上传。
class RemoteExamResultSink implements ExamResultSink {
  const RemoteExamResultSink();
  @override
  Future<List<ExamRecord>> records() async => const [];
  @override
  Future<void> addRecord(ExamRecord record) async {}
  @override
  Future<ExamDraft?> draft() async => null;
  @override
  Future<void> saveDraft(ExamDraft draft) async {}
  @override
  Future<void> clearDraft() async {}
}

/// 本机实现：整份历史存成一个 JSON。读到损坏数据按「没有历史」处理，不抛。
class LocalExamResultSink implements ExamResultSink {
  LocalExamResultSink({
    required this.storage,
    required this.subject,
    required this.userId,
    required String examId,
  }) : key = ProgressKey(subject: subject, userId: userId, scope: 'exam.$examId');

  final ProgressStorage storage;
  final SubjectCode subject;
  final UserId userId;
  final ProgressKey key;

  Future<(List<ExamRecord>, ExamDraft?)> _load() async {
    final raw = await storage.read(key);
    if (raw == null) return (<ExamRecord>[], null);
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final recs = [for (final r in (j['records'] as List? ?? const [])) ExamRecord.fromJson(r as Map<String, dynamic>)];
      final d = j['draft'];
      return (recs, d == null ? null : ExamDraft.fromJson(d as Map<String, dynamic>));
    } catch (_) {
      return (<ExamRecord>[], null);
    }
  }

  Future<void> _save(List<ExamRecord> recs, ExamDraft? draft) => storage.write(
        key,
        jsonEncode({
          'records': [for (final r in recs) r.toJson()],
          'draft': draft?.toJson(),
        }),
      );

  @override
  Future<List<ExamRecord>> records() async => (await _load()).$1;

  @override
  Future<void> addRecord(ExamRecord record) async {
    final (recs, draft) = await _load();
    final next = [record, ...recs];
    await _save(next.length > kExamHistoryLimit ? next.sublist(0, kExamHistoryLimit) : next, draft);
  }

  @override
  Future<ExamDraft?> draft() async => (await _load()).$2;

  @override
  Future<void> saveDraft(ExamDraft draft) async {
    final (recs, _) = await _load();
    await _save(recs, draft);
  }

  @override
  Future<void> clearDraft() async {
    final (recs, _) = await _load();
    await _save(recs, null);
  }
}

/// 页面与组卷用的门面。
class ExamHistoryStore {
  ExamHistoryStore(this.sink);

  /// 本机存储的便捷构造。
  factory ExamHistoryStore.local({
    required ProgressStorage storage,
    required SubjectCode subject,
    required UserId userId,
    required String examId,
  }) =>
      ExamHistoryStore(LocalExamResultSink(storage: storage, subject: subject, userId: userId, examId: examId));

  final ExamResultSink sink;

  Future<List<ExamRecord>> records() => sink.records();
  Future<ExamRecord?> last() async {
    final r = await sink.records();
    return r.isEmpty ? null : r.first;
  }

  /// 交卷：写成绩并清草稿。
  Future<void> submit(ExamRecord record) async {
    await sink.addRecord(record);
    await sink.clearDraft();
  }

  Future<ExamDraft?> draft() => sink.draft();
  Future<void> saveDraft(ExamDraft d) => sink.saveDraft(d);
  Future<void> clearDraft() => sink.clearDraft();
}
