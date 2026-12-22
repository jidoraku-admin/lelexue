import 'dart:convert';

import 'chemistry_edition.dart';

/// 附录Ⅰ 仪器图鉴与各单元「整理与提升」复盘页的数据读取（C-IN-46，决定 0085）。
String get appendixInstrumentsAssetPath =>
    chemistryAssetPath('data/chemistry_appendix_instruments.json');
String get unitReviewsAssetPath =>
    chemistryAssetPath('data/chemistry_unit_reviews.json');

class AppendixInstrument {
  const AppendixInstrument({
    required this.id,
    required this.name,
    required this.use,
    required this.caution,
    required this.page,
  });
  final String id;
  final String name;
  final String use;
  final String caution;
  final String page;
}

class ReviewNode {
  const ReviewNode(this.label, this.summary);
  final String label;
  final String summary;
}

class UnitReview {
  const UnitReview({
    required this.unit,
    required this.page,
    required this.title,
    required this.nodes,
  });
  final int unit;
  final String page;
  final String title;
  final List<ReviewNode> nodes;
}

List<AppendixInstrument> parseAppendixInstruments(String raw) {
  final m = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final i in (m['instruments'] as List).cast<Map<String, dynamic>>())
      AppendixInstrument(
        id: i['id'] as String,
        name: i['name'] as String,
        use: i['use'] as String,
        caution: i['caution'] as String,
        page: i['page'] as String,
      ),
  ];
}

List<UnitReview> parseUnitReviews(String raw) {
  final m = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final u in (m['units'] as List).cast<Map<String, dynamic>>())
      UnitReview(
        unit: u['unit'] as int,
        page: u['page'] as String,
        title: u['title'] as String,
        nodes: [
          for (final n in (u['nodes'] as List).cast<Map<String, dynamic>>())
            ReviewNode(n['label'] as String, n['summary'] as String),
        ],
      ),
  ];
}
