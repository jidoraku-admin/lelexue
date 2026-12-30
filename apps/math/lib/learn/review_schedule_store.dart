// 课末登记的间隔复习（1/3/7/15 天，MA-208）：本地保存，供「今日待复习」读取。
import 'dart:convert';

import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/spaced_review/spaced_review.dart';

import '../progress/progress_scope.dart';

class ReviewScheduleRepository {
  ReviewScheduleRepository(
    this._storage, {
    required this.userId,
    this.scope = const MathProgressScope.legacy(),
  });
  final MathProgressScope scope;
  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => scope.key(userId, 'review-schedule');

  /// 不存在、损坏或出错都返回空表。
  Future<Map<String, ReviewSchedule>> load() async {
    try {
      final raw = await scope.read(_storage, userId, 'review-schedule');
      if (raw == null) return {};
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != 1 || m['items'] is! List) return {};
      final out = <String, ReviewSchedule>{};
      for (final e in m['items'] as List) {
        try {
          final s = ReviewSchedule.fromJson((e as Map).cast<String, dynamic>());
          out[s.knowledgePointId] = s;
        } catch (_) {
          // 跳过坏记录。
        }
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<bool> save(Map<String, ReviewSchedule> schedules) async {
    try {
      await _storage.write(
        _key,
        jsonEncode({
          'version': 1,
          'items': [for (final s in schedules.values) s.toJson()],
        }),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// 今天到期（含逾期）的知识点数。
int dueReviewCount(Map<String, ReviewSchedule> schedules, DateTime today) {
  final d = DateTime(today.year, today.month, today.day);
  return schedules.values
      .where((s) => !d.isBefore(DateTime(s.dueDay.year, s.dueDay.month, s.dueDay.day)))
      .length;
}
