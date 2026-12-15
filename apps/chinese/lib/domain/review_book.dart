/// 语文间隔复习调度簿（CH-60-d，决定 0031 第 2 条：判定在数据平台，调度在学科内）。
///
/// 调度数值全部用共通 S-40-b 默认值。知识点首次达到 2★ 时登记；到期后再答题，
/// 每攒满 [reviewBatch] 题结算一次复习：更新调度，并交 ChineseMastery.recordReview
/// 判 3★（间隔复习通过）。不读系统时钟，日期由调用方传入。
library;

import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/spaced_review/spaced_review.dart';

/// 每攒满这么多道到期知识点的作答，结算一次复习。
const int reviewBatch = 3;

class ChineseReviewBook {
  ChineseReviewBook({
    SpacedReviewScheduler? scheduler,
    Iterable<ReviewSchedule> schedules = const [],
  }) : _scheduler = scheduler ?? DefaultSpacedReviewScheduler(),
       _schedules = {for (final s in schedules) s.knowledgePointId: s};

  final SpacedReviewScheduler _scheduler;
  final Map<String, ReviewSchedule> _schedules;

  /// 本次会话内各知识点待结算的到期作答 [答对, 总数]（不持久化）。
  final Map<String, List<int>> _tally = {};

  List<ReviewSchedule> get schedules => List.unmodifiable(_schedules.values);
  ReviewSchedule? scheduleOf(String kp) => _schedules[kp];

  /// 知识点首次达到 2★ 时登记；已登记则不重置。
  ReviewSchedule registerMastered(String kp, DateTime masteredOn) {
    final s = _scheduler.register(
      knowledgePointId: kp,
      masteredOn: masteredOn,
      existing: _schedules[kp],
    );
    _schedules[kp] = s;
    return s;
  }

  /// 直接记一次复习结果。知识点未登记时抛 StateError。
  ReviewSchedule recordReview({
    required String knowledgePointId,
    required int correct,
    required int total,
    required DateTime today,
  }) {
    final current = _schedules[knowledgePointId];
    if (current == null) {
      throw StateError('知识点未登记复习：$knowledgePointId');
    }
    final s = _scheduler.recordReview(
      schedule: current,
      correct: correct,
      total: total,
      today: today,
    );
    _schedules[knowledgePointId] = s;
    return s;
  }

  factory ChineseReviewBook.fromJson(
    String source, {
    SpacedReviewScheduler? scheduler,
  }) {
    final list = jsonDecode(source) as List<dynamic>;
    return ChineseReviewBook(
      scheduler: scheduler,
      schedules: [
        for (final e in list)
          ReviewSchedule.fromJson(e as Map<String, dynamic>),
      ],
    );
  }

  /// 读盘后并入：磁盘上没有的本地记录保留。
  void absorb(ChineseReviewBook other) {
    for (final s in other.schedules) {
      _schedules.putIfAbsent(s.knowledgePointId, () => s);
    }
  }

  /// 今日到期的知识点（强化队列优先，不超过每日上限）。
  DailyReviewPlan planToday(DateTime today) =>
      _scheduler.planDaily(schedules: _schedules.values.toList(), today: today);

  /// 记一道作答。若 [kp] 今日到期，则计入待结算；攒满 [reviewBatch] 题时结算一次复习，
  /// 返回 (答对, 题数)，否则返回 null。未登记或未到期的知识点返回 null。
  ({int correct, int total})? recordAnswer(
    String kp,
    bool correct,
    DateTime today,
  ) {
    if (!planToday(today).knowledgePointIds.contains(kp)) return null;
    final t = _tally.putIfAbsent(kp, () => [0, 0]);
    t[1]++;
    if (correct) t[0]++;
    if (t[1] < reviewBatch) return null;
    _tally.remove(kp);
    _schedules[kp] = _scheduler.recordReview(
      schedule: _schedules[kp]!,
      correct: t[0],
      total: t[1],
      today: today,
    );
    return (correct: t[0], total: t[1]);
  }

  /// 一次结算是否算「通过」（与调度一致）。
  bool passed(int correct, int total) =>
      correct / total >= _scheduler.params.passRate;

  String toJson() =>
      jsonEncode([for (final s in _schedules.values) s.toJson()]);

  static ChineseReviewBook? tryParse(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return ChineseReviewBook(
        schedules: [
          for (final e in list)
            ReviewSchedule.fromJson(e as Map<String, dynamic>),
        ],
      );
    } catch (_) {
      return null;
    }
  }
}

/// 按 UserId 读写复习调度簿；读写失败不阻塞学习。
class ChineseReviewBookRepository {
  ChineseReviewBookRepository(this._storage, {required this.userId});

  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => ProgressKey(
    subject: SubjectCode.chinese,
    userId: userId,
    scope: 'review-book',
  );

  Future<ChineseReviewBook> load() async {
    try {
      final raw = await _storage.read(_key);
      return (raw == null ? null : ChineseReviewBook.tryParse(raw)) ??
          ChineseReviewBook();
    } catch (_) {
      return ChineseReviewBook();
    }
  }

  Future<void> save(ChineseReviewBook b) async {
    try {
      await _storage.write(_key, b.toJson());
    } catch (_) {}
  }
}
