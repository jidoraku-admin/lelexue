// 成长一页接入（EN-T-309，growth-page.md §2、S-51-b）：导出给 hub 的三项数据。
//
// ①知识点名称表（读本科内容包，不硬编码，查不到名称的不导出）；
// ②已上线知识点总数（内容包清单）；
// ③今日待复习数（读本科自己的复习调度记录，spaced-review.md §3）。
// 只读；不新增个人信息，不写任何存储。
import 'dart:convert';

import 'data/english_assets.dart';
import 'data/progress_store.dart';
import 'data/unit_index.dart';

/// 知识点名称表：knowledgePointId → 名称。名称为空或缺失的知识点不导出。
Future<Map<String, String>> englishKnowledgePointNames() async {
  final names = <String, String>{};
  for (final unit in await const UnitIndex().load()) {
    final raw = await englishBundle.loadString(unit.assetPath);
    final points = (jsonDecode(raw) as Map<String, dynamic>)['knowledgePoints'];
    if (points is! List) continue;
    for (final p in points) {
      if (p is! Map) continue;
      final id = p['id'];
      final name = p['name'];
      if (id is String &&
          id.isNotEmpty &&
          name is String &&
          name.trim().isNotEmpty) {
        names[id] = name;
      }
    }
  }
  return names;
}

/// 已上线知识点总数（内容包清单中的知识点，按 id 去重）。
Future<int> englishKnowledgePointTotal() async =>
    (await englishKnowledgePointNames()).length;

/// 今日待复习数：本科各单元复习调度中已到期的知识点数（按知识点去重）。
///
/// 本科暂无调度记录时返回 0。本科进度存于设备本地、不分账号，[userId] 仅为与 hub 接口一致。
/// [now] 供测试注入，缺省取系统时间。
Future<int> englishDueCount(String userId, {DateTime? now}) async {
  final today = now ?? DateTime.now();
  final due = <String>{};
  for (final unit in await const UnitIndex().load()) {
    final progress = await ProgressStore(unitCode: unit.code).load();
    for (final s in progress.reviews) {
      if (s.isDue(today)) due.add(s.knowledgePointId);
    }
  }
  return due.length;
}

/// hub 约定名：`Future<int> dueCount(String userId)`。
Future<int> dueCount(String userId) => englishDueCount(userId);
