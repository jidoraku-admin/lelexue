// 成长一页接入导出（PH-IN-33，docs/architecture/shared/growth-page.md §2、S-51-b）。
//
// 供 hub 成长一页使用的三项：知识点名称表、已上线知识点总数、今日待复习数。
// 名称与总数全部来自本科内容包（knowledge-points.json），不硬编码；
// 待复习数只读本科自己的复习调度簿（spaced-review.md §3），不改存储，不引入新的个人信息。
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'data/knowledge_points.dart';
import 'review/review_loader.dart';

class PhysicsGrowthExport {
  PhysicsGrowthExport({
    required this._table,
    required this._storage,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final KnowledgePointTable _table;
  final ProgressStorage _storage;
  final DateTime Function() _now;

  /// 知识点名称表：knowledgePointId → 名称。名称为空（查不到）的不导出。
  Map<String, String> get names => {
        for (final p in _table.points)
          if (p.name.trim().isNotEmpty) p.id: p.name,
      };

  /// 已上线知识点总数（内容包清单里的知识点个数）。
  int get totalKnowledgePoints => _table.points.length;

  /// 今日待复习数；本科暂无调度记录（或 [userId] 为空）时返回 0。
  Future<int> dueCount(String userId) async {
    if (userId.isEmpty) return 0;
    final book = await ReviewBookRepository(_storage, userId: UserId(userId)).load();
    if (book.schedules.isEmpty) return 0;
    final plan = book.planToday(_now());
    return plan.knowledgePointIds.length + plan.overflow;
  }
}
