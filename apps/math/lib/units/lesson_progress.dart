// 按课的星级与解锁（MA-43-c）。星级由已有的「知识点|级别」经验记录推出，
// 不新增存储键，旧进度读入后自然映射到所属课（兼容，不清空）。
import 'dart:convert';

import 'lesson_manifest.dart';

/// 课的星级：1★＝本课每个有题知识点都已达 1★；2★＝都已达 2★。
/// 3★（搭建类达标）待搭建类上报独立级别后启用，目前最高 2★。
/// [awarded] 为经验账本的已发放键（`知识点|级别`）；[kpsWithItems] 为全部有题的知识点。
int lessonStars(
  LessonSpec lesson,
  Set<String> awarded, {
  required Set<String> kpsWithItems,
}) {
  final kps = lesson.kpIds.intersection(kpsWithItems);
  if (kps.isEmpty) return 0;
  var stars = 0;
  for (final level in [1, 2]) {
    if (kps.every((k) => awarded.contains('$k|$level'))) {
      stars = level;
    } else {
      break;
    }
  }
  return stars;
}

/// 一课「完成」（五科统一口径）＝学完且练到 1★；「闯」是加分项，不影响完成。
/// [learned] 为本课「学」是否已学完；[kpsWithItems] 为本单元有基础练习题的知识点。
/// 本课没有可练的题（挂的知识点都没有题）时，没有 1★ 可拿，学完即算完成。
bool lessonCompleted(
  LessonSpec lesson, {
  required bool learned,
  required Set<String> awarded,
  required Set<String> kpsWithItems,
}) {
  if (!learned) return false;
  if (lesson.kpIds.intersection(kpsWithItems).isEmpty) return true;
  return lessonStars(lesson, awarded, kpsWithItems: kpsWithItems) >= 1;
}

/// 课是否开放：全开开关，或其前面的非拓展课都已 ≥1★。
/// 拓展课（综合与实践）不卡其后一课。
bool isLessonUnlocked(
  LessonSpec lesson,
  int Function(LessonSpec) starsOf, {
  bool unlockAll = false,
}) {
  if (unlockAll) return true;
  for (final l in lessonsOfUnit(lesson.unitNo)) {
    if (l.lessonNo >= lesson.lessonNo) break;
    if (l.extension) continue;
    if (starsOf(l) < 1) return false;
  }
  return true;
}

String? _kpOf(dynamic e) {
  if (e is! Map) return null;
  final list = e['knowledgePoints'];
  if (list is List && list.isNotEmpty && list.first is String) {
    return list.first as String;
  }
  final one = e['knowledgePoint'];
  return one is String ? one : null;
}

/// 只保留属于 [kpIds] 的题目，返回同结构的 JSON 文本（items 可能为空数组）。
/// 题目的知识点取 `knowledgePoints` 首项或 `knowledgePoint` 字符串。
String filterItemsByKnowledgePoints(String source, Set<String> kpIds) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    return source;
  }
  final kept = [
    for (final e in decoded['items'] as List)
      if (kpIds.contains(_kpOf(e))) e,
  ];
  return jsonEncode({...decoded, 'items': kept});
}

/// 题目数据文本里的题目数量与覆盖的知识点（完整编号）。
({int count, Set<String> kps}) summarizeItems(String source) {
  final decoded = jsonDecode(source);
  final items = decoded is Map && decoded['items'] is List
      ? decoded['items'] as List
      : const [];
  return (
    count: items.length,
    kps: {
      for (final e in items)
        if (_kpOf(e) != null) _kpOf(e)!,
    },
  );
}
