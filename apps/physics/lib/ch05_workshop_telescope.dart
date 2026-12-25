// 第五章工坊「制作望远镜」纯逻辑（PH-W5，设计 physics-workshop-new-gameplay-design.md 第 4 节）。
// 搭建经共通 DragBuild（free 布局，自带 judge）；成像性质由 ch05_lens_image_observation 的透镜公式推出。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

import 'ch05_lens_image_observation.dart';

import 'package:lelexue_physics/data/option_shuffle.dart';

class TelescopePart {
  const TelescopePart(this.id, this.kind, this.label, this.focal);

  final String id;
  final String kind;
  final String label;

  /// 焦距（厘米）；非凸透镜为 null。
  final int? focal;
}

class TelescopeData {
  const TelescopeData({
    required this.id,
    required this.title,
    required this.objectDistance,
    required this.objectName,
    required this.safetyTip,
    required this.slots,
    required this.parts,
    required this.bounceTip,
    required this.gapOffsets,
    required this.predictOptions,
    required this.summaryQuestion,
    required this.summaryOptions,
    required this.summaryAnswer,
    required this.texts,
  });

  final String id;
  final String title;
  final int objectDistance;
  final String objectName;
  final String safetyTip;
  final List<DragSlot> slots;
  final List<TelescopePart> parts;
  final String bounceTip;
  final List<int> gapOffsets;
  final List<String> predictOptions;
  final String summaryQuestion;
  final List<String> summaryOptions;
  final int summaryAnswer;

  /// 页面文案（PH-IN-24：移出 Dart，键见 [telescopeTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  /// 成像性质的文字描述（文案来自数据，PH-IN-24）。
  String describe(LensResult r) {
    if (!r.imaged) return text('noImageDetail');
    final size = switch (r.size!) {
      LensSize.smaller => 'smaller',
      LensSize.same => 'same',
      LensSize.larger => 'larger',
    };
    return [
      text(r.upright ? 'upright' : 'inverted'),
      text(size),
      text(r.virtual ? 'virtualImage' : 'realImage'),
    ].join(text('resultSep'));
  }

  TelescopePart part(String id) => parts.firstWhere((p) => p.id == id);

  List<DragPart> get dragParts => [
    for (final p in parts) DragPart(id: p.id, kind: p.kind, label: p.label),
  ];

  /// 无唯一正解，由 judge 判定（框架 §10.1）。
  JudgeResult judge(Placements pl) => judgeTelescope(this, pl);

  DragBuildConfig toConfig({
    required AnswerReporter onAnswer,
    BuildResultReporter? onResult,
  }) => DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: id,
    slots: slots,
    parts: dragParts,
    judge: judge,
    shuffleSeed: 5,
  );
}

const telescopeTextKeys = [
  'noImageDetail',
  'upright',
  'inverted',
  'smaller',
  'same',
  'larger',
  'realImage',
  'virtualImage',
  'resultSep',
  'intro',
  'builtNote',
  'buildHint',
  'predictPrompt',
  'predictRight',
  'predictWrong',
  'testPrompt',
  'gapBest',
  'summaryRight',
  'summaryWrong',
  'workshopTitle',
  'submitPredict',
  'gapChip',
  'gapResult',
  'gapClear',
  'gapSlightlyBlurred',
  'gapBlurred',
  'doneStars',
  'predictOk',
  'predictOff',
];

TelescopeData parseTelescopeData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final slotsJson = (j['slots'] as List).cast<Map<String, dynamic>>();
  final summary = j['summary'] as Map<String, dynamic>;
  // 选项排布（PH-IN-67）：总结题按题干固定种子洗牌。
  final sumSh = shuffleOptions(summary['q'] as String, [
    for (final o in summary['options'] as List) o as String,
  ], (summary['answer'] as num).toInt());
  final d = TelescopeData(
    id: j['id'] as String,
    title: j['title'] as String,
    objectDistance: (j['objectDistance'] as num).toInt(),
    objectName: j['objectName'] as String,
    safetyTip: j['safetyTip'] as String,
    slots: [
      for (final s in slotsJson)
        DragSlot(
          id: s['id'] as String,
          acceptsKind: {for (final k in s['acceptsKind'] as List) k as String},
          x: (s['x'] as num).toDouble(),
          y: (s['y'] as num).toDouble(),
          w: (s['w'] as num).toDouble(),
          h: (s['h'] as num).toDouble(),
          label: s['label'] as String?,
        ),
    ],
    parts: [
      for (final p in (j['parts'] as List).cast<Map<String, dynamic>>())
        TelescopePart(
          p['id'] as String,
          p['kind'] as String,
          p['label'] as String,
          (p['focal'] as num?)?.toInt(),
        ),
    ],
    bounceTip: j['bounceTip'] as String,
    gapOffsets: [for (final o in j['gapOffsets'] as List) (o as num).toInt()],
    predictOptions: [for (final o in j['predictOptions'] as List) o as String],
    summaryQuestion: summary['q'] as String,
    summaryOptions: sumSh.options,
    summaryAnswer: sumSh.answer,
    texts: {
      for (final e in (j['texts'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    },
  );
  for (final k in telescopeTextKeys) {
    if (!d.texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  if (!d.slots.any((s) => s.id == 'objective') ||
      !d.slots.any((s) => s.id == 'eyepiece')) {
    throw const FormatException('需要 objective 与 eyepiece 两个槽位');
  }
  return d;
}

/// 两槽均为凸透镜，且物镜焦距大于目镜焦距才算对（焦距相同或颠倒不正确）。
JudgeResult judgeTelescope(TelescopeData d, Placements pl) {
  final of = pl['objective'] == null ? null : d.part(pl['objective']!).focal;
  final ef = pl['eyepiece'] == null ? null : d.part(pl['eyepiece']!).focal;
  final ok = of != null && ef != null && of > ef;
  return JudgeResult(correct: ok, perSlot: {'objective': ok, 'eyepiece': ok});
}

/// 物镜所成像的性质（由透镜公式推出，不写死）。
LensResult objectiveImage(TelescopeData d, int objectiveFocal) =>
    computeLens(d.objectDistance, objectiveFocal);

/// 预测选项下标与成像性质是否一致。选项顺序：倒立缩小实像 / 倒立放大实像 / 正立放大虚像。
bool predictionMatches(int choice, LensResult r) {
  if (!r.imaged) return false;
  final idx = r.upright ? 2 : (r.size == LensSize.larger ? 1 : 0);
  return choice == idx;
}

/// 星级（适配层按 attempt 决定，框架不计分）：第 1–2 次搭建通过且预测正确 3★；
/// 第 3–4 次通过或预测错 2★；其余 1★。
int telescopeStars({required int attempt, required bool predictionOk}) {
  if (attempt <= 2 && predictionOk) return 3;
  if (attempt <= 4) return 2;
  return 1;
}

enum GapQuality { clear, slightlyBlurred, blurred }

/// 间距档位（相对两焦距之和的偏移厘米）：判定只比较档位区间。
GapQuality gapQuality(int offset) {
  final a = offset.abs();
  if (a == 0) return GapQuality.clear;
  if (a <= 5) return GapQuality.slightlyBlurred;
  return GapQuality.blurred;
}

String gapText(TelescopeData d, GapQuality q) => switch (q) {
  GapQuality.clear => d.text('gapClear'),
  GapQuality.slightlyBlurred => d.text('gapSlightlyBlurred'),
  GapQuality.blurred => d.text('gapBlurred'),
};

/// 档位显示的间距（厘米，取整）。
int gapCm(int objectiveFocal, int eyepieceFocal, int offset) =>
    objectiveFocal + eyepieceFocal + offset;
