// CH-96：教材点对应题型（形近字、多音字、近义词替换、查字典认字）的数据读取。
// 数据为原创题目，不含课文原文（0003、0012）；只做解析，映射到现有字音配对/句中选词模板。
import 'dart:convert';

import 'package:flutter/services.dart';

import 'asset_paths.dart';

/// 数据文件的资源键。
List<String> textbookPointAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseVolumeFileKeys(
  'textbook-point-items',
  edition: edition,
  volume: volume,
);

/// 一道题：选择题（options + answer）或连线题（pairs）。
class TextbookPointItem {
  const TextbookPointItem({
    required this.id,
    required this.question,
    this.options = const [],
    this.answer,
    this.pairs = const [],
    this.why,
  });

  final String id;
  final String question;
  final List<String> options;
  final String? answer;
  final List<(String, String)> pairs;

  /// 答错时显示的一句讲解：为什么对、最容易选错的错在哪（CH-219）。
  final String? why;
}

/// 一组同类题（对应教材某页的一个点）。
class TextbookPointGroup {
  const TextbookPointGroup({
    required this.id,
    required this.unit,
    required this.page,
    required this.point,
    required this.template,
    required this.items,
  });

  final String id;
  final int unit;
  final String page;
  final String point;
  final String template;
  final List<TextbookPointItem> items;
}

/// 解析；坏条目跳过，不抛错。
List<TextbookPointGroup> parseTextbookPointItems(Map<String, dynamic> data) {
  final out = <TextbookPointGroup>[];
  for (final g in (data['groups'] as List? ?? const [])) {
    if (g is! Map || g['id'] is! String || g['unit'] is! int) continue;
    final items = <TextbookPointItem>[];
    for (final i in (g['items'] as List? ?? const [])) {
      if (i is! Map || i['id'] is! String || i['q'] is! String) continue;
      final pairs = <(String, String)>[
        for (final p in (i['pairs'] as List? ?? const []))
          if (p is List && p.length == 2) (p[0].toString(), p[1].toString()),
      ];
      final options = [
        for (final o in (i['options'] as List? ?? const [])) o.toString(),
      ];
      final answer = i['answer'] as String?;
      if (pairs.isEmpty && (answer == null || !options.contains(answer))) {
        continue;
      }
      items.add(
        TextbookPointItem(
          id: i['id'] as String,
          question: i['q'] as String,
          options: options,
          answer: answer,
          pairs: pairs,
          why: i['why'] is String && (i['why'] as String).isNotEmpty
              ? i['why'] as String
              : null,
        ),
      );
    }
    out.add(
      TextbookPointGroup(
        id: g['id'] as String,
        unit: g['unit'] as int,
        page: '${g['page'] ?? ''}',
        point: '${g['point'] ?? ''}',
        template: '${g['template'] ?? ''}',
        items: items,
      ),
    );
  }
  return out;
}

/// CH-101：语文园地、习作、口语交际自测题的资源键（第 [unit] 单元一个文件）。
List<String> gardenAssetKeys(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-garden-unit$unit.json',
  edition: edition,
  volume: volume,
);

/// 读取各单元的园地类题组（[units] 取自目录，缺省 1–8 只为兼容旧调用）；
/// 缺文件或坏文件跳过，不抛错。
Future<List<TextbookPointGroup>> loadGardenItems(
  AssetBundle bundle, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
  Iterable<int> units = const [1, 2, 3, 4, 5, 6, 7, 8],
}) async {
  final out = <TextbookPointGroup>[];
  for (final u in units) {
    for (final key in gardenAssetKeys(u, edition: edition, volume: volume)) {
      try {
        final text = await bundle.loadString(key);
        out.addAll(
          parseTextbookPointItems(jsonDecode(text) as Map<String, dynamic>),
        );
        break;
      } catch (_) {}
    }
  }
  return out;
}

/// 从资源包读取。
Future<List<TextbookPointGroup>> loadTextbookPointItems(
  AssetBundle bundle, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) async {
  for (final key in textbookPointAssetKeys(edition: edition, volume: volume)) {
    try {
      final text = await bundle.loadString(key);
      return parseTextbookPointItems(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {}
  }
  return const [];
}
