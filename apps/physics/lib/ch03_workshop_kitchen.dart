// 第三章工坊「厨房中的物态变化」（PH-W3，只做界面模拟）：排序 → 设计（DragBuild）→ 预测 → 检验 → 总结。
// 设计依据：docs/product/physics-workshop-new-gameplay-design.md 第 3 节。
// 方案是否合适由部件「档位」推出，不读取 label；煮开时间由各槽档位推出，数值为示意值，非真实烹饪参数。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';

/// 部件及其档位：2 为合理做法，0 为不合理做法。
class KitchenPart {
  const KitchenPart(this.part, this.tier);

  final DragPart part;
  final int tier;
}

class KitchenPrediction {
  const KitchenPrediction(this.q, this.options, this.why);

  final String q;
  final List<(String, String)> options;
  final String why;
}

class KitchenSummary {
  const KitchenSummary(this.q, this.options, this.answer, this.why);

  final String q;
  final List<String> options;
  final int answer;
  final String why;
}

/// 常规做法煮开所需分钟数（示意值）。
const kitchenBaseMinutes = 12;

/// 每个槽位合理 / 不合理对煮开时间的影响（分钟，示意值）。
const kitchenStepMinutes = 2;

class KitchenData {
  const KitchenData({
    required this.id,
    required this.title,
    required this.analysis,
    required this.slots,
    required this.slotLabels,
    required this.parts,
    required this.prediction,
    required this.sort,
    required this.summary,
    this.summaryMore = const [],
    required this.texts,
  });

  final String id;
  final String title;
  final List<String> analysis;
  final List<DragSlot> slots;
  final Map<String, String> slotLabels;
  final List<KitchenPart> parts;
  final KitchenPrediction prediction;
  final SortConfig Function(AnswerReporter, SortResultReporter?) sort;
  final KitchenSummary summary;

  /// 总结的后续题（升华、凝华等，PH-IN-165）；可为空。
  final List<KitchenSummary> summaryMore;

  /// 页面文案（PH-IN-24：移出 Dart，键见 [kitchenTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  Map<String, int> get _tierById => {for (final p in parts) p.part.id: p.tier};

  /// 判定：3 槽均放入合理做法记全对；只看档位，不看 label。
  JudgeResult judge(Placements placements) {
    final tiers = _tierById;
    final per = {
      for (final s in slots)
        s.id: placements.containsKey(s.id) && tiers[placements[s.id]] == 2,
    };
    return JudgeResult(correct: per.values.every((v) => v), perSlot: per);
  }

  DragBuildConfig buildConfig({
    required AnswerReporter onAnswer,
    BuildResultReporter? onResult,
  }) => DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: id,
    slots: slots,
    parts: [for (final p in parts) p.part],
    judge: judge,
    shuffleSeed: 13,
  );

  /// 合理做法的槽位数。
  int goodCount(Placements placements) {
    final tiers = _tierById;
    return slots.where((s) => tiers[placements[s.id]] == 2).length;
  }

  /// 示意煮开时间（分钟）：合理一槽减、不合理一槽加；未放置按不合理计。
  int boilMinutes(Placements placements) {
    final good = goodCount(placements);
    final bad = slots.length - good;
    return kitchenBaseMinutes + kitchenStepMinutes * (bad - good);
  }

  /// 与常规做法相比的时间变化：shorter / same / longer。
  String timeChange(Placements placements) {
    final m = boilMinutes(placements);
    if (m < kitchenBaseMinutes) return 'shorter';
    if (m > kitchenBaseMinutes) return 'longer';
    return 'same';
  }

  /// 星级（适配层按 attempt 决定）：第 1–2 次全对且预测正确 3★；
  /// 第 3–4 次全对或预测错 2★；其余 1★。
  static int stars({required int attempt, required bool predictionOk}) {
    if (attempt <= 2 && predictionOk) return 3;
    if (attempt <= 4) return 2;
    return 1;
  }

  /// 逐部位文字说明（不只靠颜色）。
  List<String> explain(Placements placements) {
    final tiers = _tierById;
    final labels = {for (final p in parts) p.part.id: p.part.label};
    final hints = {for (final p in parts) p.part.id: p.part.hint ?? ''};
    return [
      for (final s in slots)
        texts['explainLine']!
            .replaceAll('{slot}', '${slotLabels[s.id]}')
            .replaceAll(
              '{part}',
              labels[placements[s.id]] ?? texts['unplaced']!,
            )
            .replaceAll(
              '{verdict}',
              texts[tiers[placements[s.id]] == 2
                  ? 'reasonable'
                  : 'unreasonable']!,
            )
            .replaceAll('{hint}', hints[placements[s.id]] ?? ''),
    ];
  }
}

const kitchenTextKeys = [
  'workshopTitle',
  'intro',
  'start',
  'sortPrompt',
  'buildPrompt',
  'predictPrompt',
  'toTest',
  'testTime',
  'predRight',
  'predWrong',
  'toSummary',
  'summaryPrompt',
  'summaryRetry',
  'summaryNext',
  'finish',
  'doneTitle',
  'doneStars',
  'doneOk',
  'doneOff',
  'takeaway',
  'unplaced',
  'explainLine',
  'reasonable',
  'unreasonable',
];

KitchenData parseKitchenData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final slotList = j['slots'] as List;
  final pred = j['prediction'] as Map<String, dynamic>;
  final sortJ = j['sort'] as Map<String, dynamic>;
  final sm = j['summary'] as Map<String, dynamic>;
  final d = KitchenData(
    id: j['id'] as String,
    title: j['title'] as String,
    analysis: [for (final a in j['analysis'] as List) a as String],
    slots: [
      for (final s in slotList)
        DragSlot(
          id: (s as Map)['id'] as String,
          acceptsKind: {s['kind'] as String},
          x: (s['x'] as num).toDouble(),
          y: (s['y'] as num).toDouble(),
          w: (s['w'] as num).toDouble(),
          h: (s['h'] as num).toDouble(),
          label: s['label'] as String?,
        ),
    ],
    slotLabels: {
      for (final s in slotList)
        (s as Map)['id'] as String: s['label'] as String,
    },
    parts: [
      for (final p in j['parts'] as List)
        KitchenPart(
          DragPart(
            id: (p as Map)['id'] as String,
            kind: p['kind'] as String,
            label: p['label'] as String,
            hint: p['hint'] as String?,
          ),
          (p['tier'] as num).toInt(),
        ),
    ],
    prediction: KitchenPrediction(pred['q'] as String, [
      for (final o in pred['options'] as List)
        ((o as Map)['id'] as String, o['label'] as String),
    ], pred['why'] as String),
    sort: (onAnswer, onResult) => SortConfig(
      onAnswer: onAnswer,
      onResult: onResult,
      id: sortJ['id'] as String,
      shuffleSeed: (sortJ['shuffleSeed'] as num).toInt(),
      items: [
        for (final i in sortJ['items'] as List)
          SortItem(
            id: (i as Map)['id'] as String,
            label: i['label'] as String,
            hint: i['hint'] as String?,
          ),
      ],
      expectedOrder: [
        for (final e in sortJ['expectedOrder'] as List) e as String,
      ],
    ),
    summary: _summary(sm),
    summaryMore: [
      for (final m in (j['summaryMore'] as List? ?? const [])) _summary(m as Map),
    ],
    texts: {
      for (final e in (j['texts'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    },
  );
  for (final k in kitchenTextKeys) {
    if (!d.texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return d;
}

/// 选项排布（PH-IN-67）：总结题按题干固定种子洗牌。
KitchenSummary _summary(Map sm) {
  final sh = shuffleOptions(sm['q'] as String, [
    for (final o in sm['options'] as List) o as String,
  ], (sm['answer'] as num).toInt());
  return KitchenSummary(
    sm['q'] as String,
    sh.options,
    sh.answer,
    sm['why'] as String,
  );
}
