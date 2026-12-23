// CH-100：课后题要点（按课）的数据读取。每课若干「要点卡」（题目要求与方法）+ 原创选择题。
// 数据为原创，不含课文原文（0003、0012）；只做解析，题目转现有句中选词模板。
import 'dart:convert';

import 'package:flutter/services.dart';

import 'asset_paths.dart';
import 'textbook_point_items.dart';

List<String> afterClassAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-g3a-after-class-items.json',
  edition: edition,
  volume: volume,
);

/// 一张要点卡：课后题的要求与方法。
class AfterClassCard {
  const AfterClassCard({required this.point, required this.method});

  final String point;
  final String method;
}

/// 一课的课后题要点：卡 + 题（题复用教材点题结构）。
class AfterClassLesson {
  const AfterClassLesson({
    required this.lesson,
    required this.unit,
    required this.page,
    required this.cards,
    required this.group,
  });

  final int lesson;
  final int unit;
  final String page;
  final List<AfterClassCard> cards;

  /// 题目组（template 为 pinyin-match，走选择题配置）；无题时 items 为空。
  final TextbookPointGroup group;
}

/// 解析；坏条目跳过，不抛错。
List<AfterClassLesson> parseAfterClassItems(Map<String, dynamic> data) {
  final out = <AfterClassLesson>[];
  for (final l in (data['lessons'] as List? ?? const [])) {
    if (l is! Map || l['lesson'] is! int || l['unit'] is! int) continue;
    final cards = <AfterClassCard>[
      for (final c in (l['cards'] as List? ?? const []))
        if (c is Map && c['point'] is String && c['method'] is String)
          AfterClassCard(
            point: c['point'] as String,
            method: c['method'] as String,
          ),
    ];
    final parsed = parseTextbookPointItems({
      'groups': [
        {
          'id': 'ac-${l['lesson']}',
          'unit': l['unit'],
          'page': l['page'],
          'point': '课后题要点',
          'template': 'pinyin-match',
          'items': l['items'],
        },
      ],
    });
    out.add(
      AfterClassLesson(
        lesson: l['lesson'] as int,
        unit: l['unit'] as int,
        page: '${l['page'] ?? ''}',
        cards: cards,
        group: parsed.single,
      ),
    );
  }
  return out;
}

Future<List<AfterClassLesson>> loadAfterClassItems(
  AssetBundle bundle, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) async {
  for (final key in afterClassAssetKeys(edition: edition, volume: volume)) {
    try {
      final text = await bundle.loadString(key);
      return parseAfterClassItems(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {}
  }
  return const [];
}
