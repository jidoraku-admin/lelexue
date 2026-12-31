/// 「还需再练」的知识点本机记录（S-82-e）：练习与考试共用一份，两边互相看得见。
/// - 练习（每课掌握闭环）里没掌握的点 → [WeakPointStore.markPractice]，下一次单元考一定优先抽到。
/// - 考试里答错的点 → [WeakPointStore.recordExam]，练习和复习里显示「还需再练」。
/// 只存在本机已有的 ProgressStorage，不新增上传（unit-exam.md 第 6 节）。点号一律用服务端编码（kp-idmap）。
library exam_weak_points;

import 'dart:convert';

import '../core/core.dart';
import '../progress/progress_store.dart';
import 'exam_composer.dart';
import 'exam_history.dart';
import 'exam_models.dart';
import 'exam_scorer.dart';

class WeakPointStore {
  WeakPointStore({
    required this.storage,
    required this.subject,
    required this.userId,
    this.bookId,
  });

  final ProgressStorage storage;
  final SubjectCode subject;
  final UserId userId;

  /// 册标识（[ExamSpec.bookId]），给了就按册隔离。
  final String? bookId;

  ProgressKey get _key => ProgressKey(subject: subject, userId: userId, scope: bookId == null ? 'weak' : 'weak.$bookId');

  Future<Map<String, String>> _load() async {
    final raw = await storage.read(_key);
    if (raw == null) return {};
    try {
      return {for (final e in (jsonDecode(raw) as Map).entries) e.key as String: e.value as String};
    } on Object {
      return {};
    }
  }

  Future<void> _save(Map<String, String> m) => storage.write(_key, jsonEncode(m));

  /// 点号到来源（practice / exam）的快照，跨设备同步用。
  Future<Map<String, String>> snapshot() => _load();

  /// 跨设备取回：整份替换（服务端较新时调用）。
  Future<void> replaceAll(Map<String, String> m) => _save(Map.of(m));

  /// 需要再练的全部点（来源：practice 或 exam）。
  Future<Set<String>> all() async => (await _load()).keys.toSet();

  Future<bool> needsPractice(String kpId) async => (await _load()).containsKey(kpId);

  /// 练习里没掌握的点（课末结算时调用，见 LessonSummary.needPracticeIds）。
  Future<void> markPractice(Iterable<String> kpIds) async {
    final m = await _load();
    for (final id in kpIds) {
      m[id] = 'practice';
    }
    await _save(m);
  }

  /// 练习里掌握了的点：移出。
  Future<void> clear(Iterable<String> kpIds) async {
    final m = await _load();
    kpIds.forEach(m.remove);
    await _save(m);
  }

  /// 交卷后记入：没掌握的点标记「还需再练」，考试里掌握的点移出。
  Future<void> recordExam(ExamResult result) async {
    final m = await _load();
    for (final k in result.perKp) {
      if (k.mastered) {
        m.remove(k.kpId);
      } else {
        m[k.kpId] = 'exam';
      }
    }
    await _save(m);
  }

  /// 展示用：「还需再练」。点上没有记录返回 null。
  Future<String?> labelOf(String kpId) async => await needsPractice(kpId) ? '还需再练' : null;
}

/// 组卷用的历史：最近出过的题、考试里错过的点（最近一次）并上练习里没掌握的点、考到过的点。
Future<ExamComposeHistory> buildExamComposeHistory({
  required ExamHistoryStore history,
  required WeakPointStore weak,
  required List<ExamScope> scopes,
  int recentAttempts = 3,
}) async {
  final recent = <String>{};
  for (final s in scopes) {
    recent.addAll((await history.load(s)).recentQuestionIds(recentAttempts));
  }
  return ExamComposeHistory(
    recentQuestionIds: recent,
    wrongKpIds: {...await history.wrongKpIds(scopes), ...await weak.all()},
    seenKpIds: await history.seenKpIds(scopes),
  );
}
