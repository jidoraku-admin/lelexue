import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:shared/game_kit/game_kit.dart';

import 'chemistry_edition.dart';

/// F-02 实验步骤排序题的数据加载与适配（0024 数据化；设计 chemistry-f02-sort-design.md）。
String get moreSortAssetPath =>
    chemistryAssetPath('data/chemistry_more_sort.json');
String get unit2SortAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_sort.json');

/// 一道排序题（已校验）。
class SortQuestion {
  const SortQuestion({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.safety,
    required this.items,
    required this.expectedOrder,
    required this.critical,
    required this.lockCorrect,
    required this.shuffleSeed,
    required this.explain,
    required this.criticalTip,
  });

  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final String safety;
  final List<SortItem> items;
  final List<String> expectedOrder;
  final List<String> critical;
  final bool lockCorrect;
  final int shuffleSeed;
  final String explain;
  final String criticalTip;

  /// 转为框架配置（linear，本批无 groups）。
  SortConfig toConfig({
    required AnswerReporter onAnswer,
    SortResultReporter? onResult,
  }) => SortConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: id,
    items: items,
    expectedOrder: expectedOrder,
    critical: critical,
    lockCorrect: lockCorrect,
    shuffleSeed: shuffleSeed,
  );
}

final RegExp _dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');
final RegExp _risky = RegExp(r'加热|燃烧|电解');

/// 解析并校验。数据不合法时抛 FormatException。
List<SortQuestion> parseSortQuestions(String raw) {
  final root = jsonDecode(raw) as Map<String, dynamic>;
  final tips = (root['criticalTips'] as Map<String, dynamic>? ?? {});
  final out = <SortQuestion>[];
  for (final s in root['sorts'] as List<dynamic>) {
    final m = s as Map<String, dynamic>;
    final id = m['id'] as String;
    final items = [
      for (final o in m['options'] as List<dynamic>)
        SortItem(
          id: o['id'] as String,
          label: o['label'] as String,
          hint: o['hint'] as String?,
        ),
    ];
    final ids = items.map((e) => e.id).toList();
    final order = [
      for (final x in (m['answer'] as Map<String, dynamic>)['order'] as List)
        x as String,
    ];
    if (items.length < 3 || items.length > 8) {
      throw FormatException('$id 步骤数须在 3–8');
    }
    if (ids.toSet().length != ids.length ||
        order.toSet().length != order.length ||
        !ids.toSet().containsAll(order) ||
        order.length != ids.length) {
      throw FormatException('$id options 与 answer.order 的 id 须一致且不重复');
    }
    for (final i in items) {
      if (_dosage.hasMatch(i.label)) {
        throw FormatException('$id 步骤标签含剂量：${i.label}');
      }
    }
    final extra = m['extra'] as Map<String, dynamic>;
    final critical = [
      for (final c in extra['critical'] as List<dynamic>) c as String,
    ];
    if (!ids.toSet().containsAll(critical)) {
      throw FormatException('$id critical 含未知步骤');
    }
    final safety = (m['safety'] as String?) ?? '';
    final title = m['title'] as String;
    final risky =
        _risky.hasMatch(title) || items.any((i) => _risky.hasMatch(i.label));
    if (risky && safety.isEmpty) {
      throw FormatException('$id 加热/燃烧/电解类题须有 safety');
    }
    if (((m['explain'] as String?) ?? '').isEmpty) {
      throw FormatException('$id 须有 explain');
    }
    out.add(
      SortQuestion(
        id: id,
        knowledgePointId: m['knowledgePointId'] as String,
        level: m['level'] as int,
        title: title,
        safety: safety,
        items: items,
        expectedOrder: order,
        critical: critical,
        lockCorrect: extra['lockCorrect'] as bool? ?? false,
        shuffleSeed: extra['shuffleSeed'] as int? ?? 0,
        explain: m['explain'] as String,
        criticalTip: tips[id] as String? ?? '',
      ),
    );
  }
  return out;
}

Future<List<SortQuestion>> loadUnit2Sorts(AssetBundle bundle) async =>
    parseSortQuestions(await bundle.loadString(unit2SortAssetPath));

/// 其余单元（S1-1、S2-2、S4-1、S4-3、S6-1、S7-1）排序题。
Future<List<SortQuestion>> loadMoreSorts(AssetBundle bundle) async =>
    parseSortQuestions(await bundle.loadString(moreSortAssetPath));
