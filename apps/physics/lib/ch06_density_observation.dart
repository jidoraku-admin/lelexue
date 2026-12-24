// 第六章「测量液体和固体的密度」观测关（PH-603）：先预测，再排序测量步骤（S-21 SortOrder），
// 最后对照读数算出密度。框架只管排序；密度由读数推出，不写死。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';

class DensityPrediction {
  const DensityPrediction(this.q, this.options, this.answer);

  final String q;
  final List<String> options;
  final int answer;

  bool isCorrect(int choice) => choice == answer;
}

/// 对照用读数。石块用 m、v1、v2；液体用 m1（杯和盐水）、m2（杯和剩余盐水）、v，质量 = m1 − m2。
class DensityReading {
  const DensityReading({this.m, this.m1, this.m2, this.v1, this.v2, this.v});

  final double? m;
  final double? m1;
  final double? m2;
  final double? v1;
  final double? v2;
  final double? v;

  double get mass => m ?? (m1! - m2!);
  double get volume => v ?? (v2! - v1!);

  /// ρ = m / V，单位 g/cm³（1 mL = 1 cm³）。
  double get density => mass / volume;
}

class DensitySort {
  const DensitySort({
    required this.id,
    required this.stars,
    required this.story,
    required this.shuffleSeed,
    required this.items,
    required this.expectedOrder,
    required this.groups,
    required this.reading,
  });

  final String id;
  final int stars;
  final String story;
  final int shuffleSeed;
  final List<SortItem> items;
  final List<String> expectedOrder;
  final List<List<String>> groups;
  final DensityReading reading;

  SortConfig toConfig({
    required AnswerReporter onAnswer,
    SortResultReporter? onResult,
  }) => SortConfig(
    onAnswer: onAnswer,
    id: id,
    items: items,
    expectedOrder: expectedOrder,
    shuffleSeed: shuffleSeed,
    groups: groups,
    onResult: onResult,
  );
}

class DensityData {
  const DensityData(this.predictions, this.sorts, this.texts);

  final List<DensityPrediction> predictions;
  final List<DensitySort> sorts;

  /// 页面文案（PH-IN-24：移出 Dart，键见 [densityTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

const densityTextKeys = [
  'pageTitle',
  'predPrompt',
  'predRight',
  'predWrong',
  'next',
  'sortPrompt',
  'sortHint',
  'conclusion',
  'readingText',
  'continue',
  'doneTitle',
  'doneScore',
  'takeaway',
];

DensityData parseDensityData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  double? n(Map r, String k) => (r[k] as num?)?.toDouble();
  DensityReading reading(Map r) => DensityReading(
    m: n(r, 'm'),
    m1: n(r, 'm1'),
    m2: n(r, 'm2'),
    v1: n(r, 'v1'),
    v2: n(r, 'v2'),
    v: n(r, 'v'),
  );
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in densityTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return DensityData(
    [for (final p in j['predictions'] as List) _densityQ(p as Map)],
    [
      for (final s in j['sorts'] as List)
        DensitySort(
          id: (s as Map)['id'] as String,
          stars: (s['stars'] as num).toInt(),
          story: s['story'] as String,
          shuffleSeed: (s['shuffleSeed'] as num).toInt(),
          items: [
            for (final i in s['items'] as List)
              SortItem(
                id: (i as Map)['id'] as String,
                label: i['label'] as String,
                hint: i['hint'] as String?,
              ),
          ],
          expectedOrder: [
            for (final e in s['expectedOrder'] as List) e as String,
          ],
          groups: [
            for (final g in s['groups'] as List)
              [for (final e in g as List) e as String],
          ],
          reading: reading(s['reading'] as Map),
        ),
    ],
    texts,
  );
}

/// 对照文案：由读数算出质量、体积与密度。
String densityConclusion(DensitySort s, DensityData d) {
  final r = s.reading;
  return d.text('readingText', {
    'mass': r.mass.toStringAsFixed(0),
    'volume': r.volume.toStringAsFixed(0),
    'density': r.density.toStringAsFixed(2),
  });
}

/// 选项排布（PH-IN-67）：按题干固定种子洗牌。
DensityPrediction _densityQ(Map p) {
  final sh = shuffleOptions(p['q'] as String, [
    for (final o in p['options'] as List) o as String,
  ], (p['answer'] as num).toInt());
  return DensityPrediction(p['q'] as String, sh.options, sh.answer);
}
