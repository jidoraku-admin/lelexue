// 成长一页接入（EN-T-309，growth-page.md §2、S-51-b）：导出给 hub 的三项数据。
//
// ①知识点名称表（读本科内容包，不硬编码，查不到名称的不导出）；
// ②已上线知识点总数（内容包清单）；
// ③今日待复习数（读本科自己的复习调度记录，spaced-review.md §3）。
// 只读；不新增个人信息，不写任何存储。
import 'dart:convert';

import 'data/english_assets.dart';
import 'data/english_edition.dart';
import 'data/english_editions.dart';
import 'data/progress_store.dart';
import 'data/unit_index.dart';
import 'data/user_scope.dart';

/// hub 成长页不经入口读取：还没选定册时用缺省册。
Future<void> _ensureVolume() async {
  if (!englishVolumeSelected) await ensureEnglishVolume();
}

/// 知识点名称表：knowledgePointId → 名称。名称为空或缺失的知识点不导出。
Future<Map<String, String>> englishKnowledgePointNames() async {
  await _ensureVolume();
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
/// 本科暂无调度记录时返回 0。本科进度存于设备本地，按学生分开保存（data/user_scope.dart），读之前先换成 [userId] 的。
/// [now] 供测试注入，缺省取系统时间。
Future<int> englishDueCount(String userId, {DateTime? now}) async {
  await ensureEnglishUser(userId); // 换学生登录后读的是这名学生的本地数据
  await _ensureVolume();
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

/// 已开始学的数（S-81-m）：本机各单元里作答过或已掌握的知识点，加上拿过星的课（按「单元#课号」去重），
/// 不超过名称表里的知识点总数。
///
/// 英语的服务端掌握记录要「应用题 5 题、正确率 ≥ 80%」才有 2★ 事件，词卡拖拼等玩法只记星不记逐题作答，
/// 所以只做了一两课时首页卡会一直显示「还没开始」，而课程页已显示进度；hub 用本数补上（取两者较大值）。
/// 只读，不写任何存储。
Future<int> englishStartedCount(String userId) async {
  await ensureEnglishUser(userId);
  final names = await englishKnowledgePointNames();
  final started = <String>{};
  final lessonOf = RegExp(r'^lesson-(\d+)-');
  for (final unit in await const UnitIndex().load()) {
    final progress = await ProgressStore(unitCode: unit.code).load();
    for (final a in progress.attempts) {
      if (names.containsKey(a.knowledgePointId)) started.add(a.knowledgePointId);
    }
    for (final key in progress.mastered) {
      final i = key.lastIndexOf('#');
      final id = i < 0 ? key : key.substring(0, i);
      if (names.containsKey(id)) started.add(id);
    }
    for (final e in progress.stars.entries) {
      final m = lessonOf.firstMatch(e.key);
      if (m != null && e.value > 0) started.add('${unit.code}#lesson${m.group(1)}');
    }
  }
  return started.length > names.length ? names.length : started.length;
}

/// hub 约定名：`Future<int> dueCount(String userId)`。
Future<int> dueCount(String userId) => englishDueCount(userId);
