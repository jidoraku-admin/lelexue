// 第五章「凸透镜成像的规律」观测关纯逻辑（原创）：先预测成像性质，再对照模拟；结论由 1/u+1/v=1/f 推出。
import 'dart:convert';

import 'package:lelexue_physics/data/option_shuffle.dart';

enum LensSize { smaller, same, larger }

enum LensRegion { beyondTwoF, atTwoF, betweenFAndTwoF, atF, insideF }

/// 某物距下的成像结果。
class LensResult {
  const LensResult({
    required this.imaged,
    required this.size,
    required this.upright,
    required this.virtual,
    required this.image,
  });

  final bool imaged;
  final LensSize? size;
  final bool upright;
  final bool virtual;

  /// 像到透镜的距离（厘米，取整）；虚像为与物同侧的距离；不成像为 null。
  final int? image;
}

LensRegion regionOf(int u, int f) {
  if (u > 2 * f) return LensRegion.beyondTwoF;
  if (u == 2 * f) return LensRegion.atTwoF;
  if (u > f) return LensRegion.betweenFAndTwoF;
  if (u == f) return LensRegion.atF;
  return LensRegion.insideF;
}

/// 由透镜公式推出成像结果，不写死。判定只比较性质与区间，显示取整不影响判定。
LensResult computeLens(int u, int f) {
  final region = regionOf(u, f);
  if (region == LensRegion.atF) {
    return const LensResult(
      imaged: false,
      size: null,
      upright: false,
      virtual: false,
      image: null,
    );
  }
  // 1/v = 1/f - 1/u；v<0 表示虚像。
  final v = 1 / (1 / f - 1 / u);
  final LensSize size;
  if (region == LensRegion.atTwoF) {
    size = LensSize.same;
  } else {
    size = v.abs() / u < 1 ? LensSize.smaller : LensSize.larger;
  }
  return LensResult(
    imaged: true,
    size: size,
    upright: v < 0,
    virtual: v < 0,
    image: v.abs().round(),
  );
}

class LensStage {
  const LensStage(this.label, this.object, this.star);

  final String label;
  final int object;
  final int star;
}

class LensQuestion {
  const LensQuestion(this.q, this.options, this.answer, this.star);

  final String q;
  final List<String> options;
  final int answer;
  final int star;

  bool isCorrect(int choice) => choice == answer;
}

/// 页面文案键（PH-IN-24：文案在数据文件 texts 中，缺键解析即报错）。
const lensTextKeys = [
  'title',
  'intro',
  'sizeLabel',
  'uprightLabel',
  'virtualLabel',
  'smaller',
  'same',
  'larger',
  'upright',
  'inverted',
  'realImage',
  'virtualImage',
  'submit',
  'moveLamp',
  'stageChip',
  'compare',
  'noImage',
  'noImageDetail',
  'whereVirtual',
  'whereReal',
  'reading',
  'correctItems',
  'itemSize',
  'itemUpright',
  'itemVirtual',
  'itemSep',
  'resultSep',
  'fact',
  'virtualExtra',
  'conclusionRight',
  'conclusionWrong',
];

class LensData {
  const LensData(this.focal, this.stages, this.questions, this.texts);

  final int focal;
  final List<LensStage> stages;
  final List<LensQuestion> questions;

  /// 页面文案（键见 [lensTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  String sizeLabel(LensSize s) => text(switch (s) {
    LensSize.smaller => 'smaller',
    LensSize.same => 'same',
    LensSize.larger => 'larger',
  });

  /// 成像结果的文字描述（文案来自数据）。
  String describe(LensResult r) {
    if (!r.imaged) return text('noImageDetail');
    return [
      text(r.upright ? 'upright' : 'inverted'),
      sizeLabel(r.size!),
      text(r.virtual ? 'virtualImage' : 'realImage'),
    ].join(text('resultSep'));
  }

  /// 按物距所在区间直说成像规律（PH-IN-179）：物距与 F、2F 的关系决定像的性质。
  String rule(int object) {
    final key = object > 2 * focal
        ? 'ruleBeyond2f'
        : object == 2 * focal
        ? 'ruleAt2f'
        : object > focal
        ? 'ruleBetween'
        : object == focal
        ? 'ruleAtF'
        : 'ruleInsideF';
    return text(key, {'object': object});
  }

  String conclusion(bool predictionCorrect, LensResult r, {int? object}) {
    final args = {
      'fact': text('fact', {'result': describe(r)}),
      'extra': r.virtual ? text('virtualExtra') : '',
      'rule': object == null ? '' : rule(object),
    };
    return text(
      predictionCorrect ? 'conclusionRight' : 'conclusionWrong',
      args,
    );
  }

  LensStage stageFor(String label) =>
      stages.firstWhere((s) => s.label == label);

  LensResult resultFor(LensStage s) => computeLens(s.object, focal);
}

LensData parseLensData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final texts = {
    for (final e in (j['texts'] as Map<String, dynamic>).entries)
      e.key: e.value as String,
  };
  for (final k in lensTextKeys) {
    if (!texts.containsKey(k)) throw FormatException('texts 缺少 $k');
  }
  return LensData(
    (j['focal'] as num).toInt(),
    [
      for (final s in j['stages'] as List)
        LensStage(
          (s as Map)['label'] as String,
          (s['object'] as num).toInt(),
          (s['star'] as num).toInt(),
        ),
    ],
    [for (final q in j['questions'] as List) _lensQ(q as Map)],
    texts,
  );
}

/// 预测三项：大小、正倒、虚实。
class LensPrediction {
  const LensPrediction(this.size, this.upright, this.virtual);

  final LensSize size;
  final bool upright;
  final bool virtual;
}

/// 各项是否正确，便于部分正确时高亮；不成像档位三项均不正确。
({bool size, bool upright, bool virtual}) judgePrediction(
  LensPrediction p,
  LensResult r,
) {
  return (
    size: r.imaged && p.size == r.size,
    upright: r.imaged && p.upright == r.upright,
    virtual: r.imaged && p.virtual == r.virtual,
  );
}

/// 三项都对才算预测正确。
bool predictionAllCorrect(LensPrediction p, LensResult r) {
  final j = judgePrediction(p, r);
  return j.size && j.upright && j.virtual;
}

/// 调节至少 3 个不同档位后才可对照。
bool canCompare(Set<String> triedStages) => triedStages.length >= 3;

/// 选项排布（PH-IN-67）：按题干固定种子洗牌。
LensQuestion _lensQ(Map q) {
  final sh = shuffleOptions(q['q'] as String, [
    for (final o in q['options'] as List) o as String,
  ], (q['answer'] as num).toInt());
  return LensQuestion(
    q['q'] as String,
    sh.options,
    sh.answer,
    (q['star'] as num).toInt(),
  );
}
