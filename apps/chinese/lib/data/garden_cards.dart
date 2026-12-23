// CH-106：语文园地各栏与快乐读书吧学页卡的数据读取。
// 只含栏目任务与方法，日积月累只登记篇名与条数，不含课文原文（0003、0012）。
import 'dart:convert';

import 'package:flutter/services.dart';

import 'asset_paths.dart';

List<String> gardenCardsAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-g3a-garden-cards.json',
  edition: edition,
  volume: volume,
);

/// 一栏的任务与方法。
class GardenColumnCard {
  const GardenColumnCard({
    required this.column,
    required this.task,
    required this.method,
  });

  final String column;
  final String task;
  final String method;
}

/// 一个单元的语文园地。
class GardenUnit {
  const GardenUnit({
    required this.unit,
    required this.garden,
    required this.page,
    required this.cards,
    this.rijiKind,
    this.rijiTitle,
    this.rijiCount = 0,
    this.readingBarTitle,
    this.readingBarBooks = const [],
  });

  final int unit;
  final String garden;
  final String page;
  final List<GardenColumnCard> cards;

  /// 日积月累：古诗登记篇名，句子只登记条数。
  final String? rijiKind;
  final String? rijiTitle;
  final int rijiCount;

  /// 快乐读书吧（只有第 4 单元）：书名与自评打卡项。
  final String? readingBarTitle;
  final List<(String, List<String>)> readingBarBooks;
}

/// 解析；坏条目跳过，不抛错。
List<GardenUnit> parseGardenCards(Map<String, dynamic> data) {
  final out = <GardenUnit>[];
  for (final u in (data['units'] as List? ?? const [])) {
    if (u is! Map || u['unit'] is! int || u['garden'] is! String) continue;
    final cards = <GardenColumnCard>[
      for (final c in (u['cards'] as List? ?? const []))
        if (c is Map &&
            c['column'] is String &&
            c['task'] is String &&
            c['method'] is String)
          GardenColumnCard(
            column: c['column'] as String,
            task: c['task'] as String,
            method: c['method'] as String,
          ),
    ];
    final riji = u['riji'];
    final bar = u['readingBar'];
    out.add(
      GardenUnit(
        unit: u['unit'] as int,
        garden: u['garden'] as String,
        page: '${u['page'] ?? ''}',
        cards: cards,
        rijiKind: riji is Map ? riji['kind'] as String? : null,
        rijiTitle: riji is Map ? riji['title'] as String? : null,
        rijiCount: riji is Map && riji['count'] is int
            ? riji['count'] as int
            : 0,
        readingBarTitle: bar is Map ? bar['title'] as String? : null,
        readingBarBooks: [
          if (bar is Map)
            for (final b in (bar['books'] as List? ?? const []))
              if (b is Map && b['title'] is String)
                (
                  b['title'] as String,
                  [
                    for (final c in (b['checkin'] as List? ?? const []))
                      if (c is String) c,
                  ],
                ),
        ],
      ),
    );
  }
  return out;
}

Future<List<GardenUnit>> loadGardenCards(
  AssetBundle bundle, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) async {
  for (final key in gardenCardsAssetKeys(edition: edition, volume: volume)) {
    try {
      final text = await bundle.loadString(key);
      return parseGardenCards(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {}
  }
  return const [];
}
