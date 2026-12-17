// 第五章「凸透镜成像的规律」观测关纯逻辑（原创）：先预测成像性质，再对照模拟；结论由 1/u+1/v=1/f 推出。
import 'dart:convert';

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

class LensData {
  const LensData(this.focal, this.stages, this.questions, this.ui);

  /// 页面固定文案（来自关卡数据 ui 块，PH-IN-24）。
  final Map<String, String> ui;

  /// 取文案并替换 {占位}。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = ui[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  final int focal;
  final List<LensStage> stages;
  final List<LensQuestion> questions;

  LensStage stageFor(String label) =>
      stages.firstWhere((s) => s.label == label);

  LensResult resultFor(LensStage s) => computeLens(s.object, focal);
}

LensData parseLensData(String source) {
  final j = jsonDecode(source) as Map<String, dynamic>;
  final ui = j['ui'];
  if (ui is! Map) {
    throw const FormatException('ch05-observation-lens-image：缺少 ui 块');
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
    [
      for (final q in j['questions'] as List)
        LensQuestion(
          (q as Map)['q'] as String,
          [for (final o in q['options'] as List) o as String],
          (q['answer'] as num).toInt(),
          (q['star'] as num).toInt(),
        ),
    ],
    {for (final e in ui.entries) e.key as String: e.value as String},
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

String describeResult(LensResult r) {
  if (!r.imaged) return '不成像（光线平行射出）';
  final size = switch (r.size!) {
    LensSize.smaller => '缩小',
    LensSize.same => '等大',
    LensSize.larger => '放大',
  };
  return '${r.upright ? '正立' : '倒立'}、$size、${r.virtual ? '虚像' : '实像'}';
}

/// 与 [describeResult] 相同，文案取自关卡数据。
String describeResultFrom(LensData d, LensResult r) {
  if (!r.imaged) return d.text('noImageLong');
  final size = d.text(switch (r.size!) {
    LensSize.smaller => 'smaller',
    LensSize.same => 'same',
    LensSize.larger => 'larger',
  });
  return '${d.text(r.upright ? 'upright' : 'inverted')}、$size、'
      '${d.text(r.virtual ? 'virtualImage' : 'real')}';
}

String lensConclusionFrom(LensData d, bool predictionCorrect, LensResult r) {
  final fact = d.text('fact', {'result': describeResultFrom(d, r)});
  final extra = r.virtual ? d.text('virtualNote') : '';
  return d.text(predictionCorrect ? 'right' : 'wrong', {
    'fact': fact,
    'extra': extra,
  });
}
