// 第二章工坊「隔音房间模型」（PH-W2）：设计（DragBuild）→ 预测 → 检验 → 总结（SortOrder）。
// 设计依据：docs/product/physics-workshop-new-gameplay-design.md 第 2 节。
// 材料是否合适由「隔声档」推出，不读取 label；噪声档位由各部件档位推出，不写死。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';

/// 部件及其隔声档：0 低、1 中、2 高。
class SoundPart {
  const SoundPart(this.part, this.tier);

  final DragPart part;
  final int tier;
}

class SoundPrediction {
  const SoundPrediction(this.q, this.options, this.why);

  final String q;
  final List<(String, String)> options;
  final String why;
}

class SoundSummary {
  const SoundSummary(this.q, this.options, this.answer, this.why);

  final String q;
  final List<String> options;
  final int answer;
  final String why;
}

class SoundproofData {
  const SoundproofData({
    required this.id,
    required this.title,
    required this.scenario,
    required this.buildHint,
    required this.takeaway,
    required this.analysis,
    required this.slots,
    required this.slotLabels,
    required this.parts,
    required this.prediction,
    required this.sort,
    required this.summary,
    required this.texts,
  });

  final String id;
  final String title;
  final String scenario; // 开场情境（数据 scenario）
  final String buildHint; // 设计阶段提示（数据 buildHint）
  final String takeaway; // 本关收获（数据 takeaway）
  final List<String> analysis;
  final List<DragSlot> slots;
  final Map<String, String> slotLabels;
  final List<SoundPart> parts;
  final SoundPrediction prediction;
  final SortConfig Function(AnswerReporter, SortResultReporter?) sort;
  final SoundSummary summary;

  /// 页面文案（PH-IN-24：移出 Dart，键见 [soundproofTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  Map<String, int> get _tierById => {for (final p in parts) p.part.id: p.tier};

  /// 判定：5 槽均放入高档部件记全对；只看档位，不看 label。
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
    shuffleSeed: 11,
  );

  /// 最薄弱的槽位 id；全部高档则返回 none。并列取先出现者。
  String weakest(Placements placements) {
    final tiers = _tierById;
    var worst = 'none';
    var low = 2;
    for (final s in slots) {
      final t = tiers[placements[s.id]] ?? 0;
      if (t < low) {
        low = t;
        worst = s.id;
      }
    }
    return worst;
  }

  /// 噪声档位：0 安静、1 较吵、2 很吵；由各槽与满档的差推出。
  int noiseLevel(Placements placements) {
    final tiers = _tierById;
    var missing = 0;
    for (final s in slots) {
      missing += 2 - (tiers[placements[s.id]] ?? 0);
    }
    if (missing == 0) return 0;
    return missing <= 3 ? 1 : 2;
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
    return [
      for (final s in slots)
        text('explainLine', {
          'slot': slotLabels[s.id]!,
          'part': labels[placements[s.id]] ?? text('unplaced'),
          'tier': text('tier${tiers[placements[s.id]] ?? 0}'),
        }),
    ];
  }
}

const soundproofTextKeys = [
  'pageTitle',
  'scenario',
  'startBuild',
  'skipAnalysis',
  'buildHint',
  'predict',
  'startTest',
  'noise',
  'noise0',
  'noise1',
  'noise2',
  'predMatch',
  'predMismatch',
  'toSort',
  'sortTitle',
  'summaryTitle',
  'retry',
  'finish',
  'doneTitle',
  'stars',
  'predOk',
  'predOff',
  'takeaway',
  'tier0',
  'tier1',
  'tier2',
  'unplaced',
  'explainLine',
];

SoundproofData parseSoundproofData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final slotList = j['slots'] as List;
  final pred = j['prediction'] as Map<String, dynamic>;
  final sortJ = j['sort'] as Map<String, dynamic>;
  final sm = j['summary'] as Map<String, dynamic>;
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in soundproofTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return SoundproofData(
    texts: texts,
    id: j['id'] as String,
    title: j['title'] as String,
    scenario: j['scenario'] as String,
    buildHint: j['buildHint'] as String,
    takeaway: j['takeaway'] as String,
    analysis: [for (final a in j['analysis'] as List) a as String],
    slots: [
      for (final s in slotList)
        DragSlot(
          id: (s as Map)['id'] as String,
          acceptsKind: {s['kind'] as String},
          label: s['label'] as String?,
          x: (s['x'] as num).toDouble(),
          y: (s['y'] as num).toDouble(),
          w: (s['w'] as num).toDouble(),
          h: (s['h'] as num).toDouble(),
        ),
    ],
    slotLabels: {
      for (final s in slotList)
        (s as Map)['id'] as String: s['label'] as String,
    },
    parts: [
      for (final p in j['parts'] as List)
        SoundPart(
          DragPart(
            id: (p as Map)['id'] as String,
            kind: p['kind'] as String,
            label: p['label'] as String,
            hint: p['hint'] as String?,
          ),
          (p['tier'] as num).toInt(),
        ),
    ],
    prediction: SoundPrediction(pred['q'] as String, [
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
  );
}

/// 选项排布（PH-IN-67）：总结题按题干固定种子洗牌。
SoundSummary _summary(Map sm) {
  final sh = shuffleOptions(sm['q'] as String, [
    for (final o in sm['options'] as List) o as String,
  ], (sm['answer'] as num).toInt());
  return SoundSummary(
    sm['q'] as String,
    sh.options,
    sh.answer,
    sm['why'] as String,
  );
}
