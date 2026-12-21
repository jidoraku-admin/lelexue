// 物理成长一页导出（PH-IN-33，docs/architecture/shared/growth-page.md §2、S-51-b）。
//
// 供 hub 成长一页读取三项：①知识点名称表；②已上线知识点总数；③今日待复习数。
// 名称与总数都来自本科内容包（知识点表），不硬编码；待复习数只读本科复习调度簿。
// hub 的注入由 S-61-a 负责，本文件不依赖 hub。
import 'package:flutter/services.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'data/knowledge_points.dart';
import 'review/review_loader.dart';

class PhysicsGrowthExport {
  PhysicsGrowthExport({
    required AssetBundle bundle,
    this.storage,
    this.clock = DateTime.now,
  }) : _repository = KnowledgePointRepository(bundle);

  final KnowledgePointRepository _repository;

  /// 本科进度存储；为 null 时没有调度记录，待复习数为 0。
  final ProgressStorage? storage;
  final DateTime Function() clock;

  /// 知识点 id → 名称。名称为空的不导出。
  Future<Map<String, String>> names() async {
    final table = await _repository.load();
    return {
      for (final p in table.points)
        if (p.name.trim().isNotEmpty) p.id: p.name,
    };
  }

  /// 已上线知识点总数（内容包知识点表条目数）。
  Future<int> totalCount() async => (await _repository.load()).points.length;

  /// 今日待复习数：读本科调度簿；无记录或读取失败返回 0。
  Future<int> dueCount(String userId) async {
    final s = storage;
    if (s == null || userId.trim().isEmpty) return 0;
    final book = await ReviewBookRepository(s, userId: UserId(userId)).load();
    return book.planToday(clock()).knowledgePointIds.length;
  }
}
