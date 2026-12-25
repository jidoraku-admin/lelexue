import 'dart:convert';

import 'option_shuffle.dart';

/// 第 2–7 单元新实验交互的数据模型（CX-01，设计稿 docs/product/chemistry-experiments-u2-u7.md §2）。
/// 三类学科内交互：现象预测、变量控制、找错。题面一律数据化（0024）。

String _str(Map<String, dynamic> m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) {
    throw FormatException('字段 $k 必须是非空字符串');
  }
  return v;
}

List<dynamic> _list(Map<String, dynamic> m, String k) {
  final v = m[k];
  if (v is! List || v.isEmpty) throw FormatException('字段 $k 必须是非空数组');
  return v;
}

Map<String, dynamic> _obj(Object? v) {
  if (v is! Map<String, dynamic>) throw const FormatException('元素必须是对象');
  return v;
}

/// 现象预测（X2-2、X3-1、X4-3、X6-1、X7-3）：先读安全提示，再选预测，再看结果与解释。
class PredictionExperiment {
  const PredictionExperiment({
    required this.id,
    required this.unit,
    required this.safety,
    required this.setup,
    required this.options,
    required this.answerIndex,
    required this.explain,
    required this.phenomenonKey,
    required this.source,
  });

  factory PredictionExperiment.fromJson(
    Map<String, dynamic> m, {
    SlotBalancer? balancer,
  }) {
    final options = _list(m, 'options').cast<String>();
    final answer = m['answer'];
    if (answer is! int || answer < 0 || answer >= options.length) {
      throw const FormatException('answer 必须是 options 的下标');
    }
    final safety = m['safety'];
    if (safety != null && safety is! String) {
      throw const FormatException('safety 必须是字符串');
    }
    final id = _str(m, 'id');
    // C-IN-70：同一文件内按位置均衡放置正确项，避免小样本偏位。
    final sh = balancer == null
        ? shuffleOptions(id, options, answer)
        : placeOptions(id, options, answer, balancer.next(options.length));
    return PredictionExperiment(
      id: id,
      unit: _str(m, 'unit'),
      safety: (safety as String?) ?? '',
      setup: _str(m, 'setup'),
      options: sh.options,
      answerIndex: sh.answerIndex,
      explain: _str(m, 'explain'),
      phenomenonKey: _str(m, 'phenomenonKey'),
      source: _str(m, 'source'),
    );
  }

  final String id;
  final String unit;

  /// 非空时必须先展示并确认，才进入预测。
  final String safety;
  final String setup;
  final List<String> options;
  final int answerIndex;
  final String explain;

  /// 结果动画键（CX-02-d 分镜）。
  final String phenomenonKey;
  final String source;

  bool get needsSafetyGate => safety.trim().isNotEmpty;
  bool isCorrect(int selected) => selected == answerIndex;
}

/// 变量控制（X7-1）：恰好一个因素改变才是合格对照。
class VariableControlExperiment {
  const VariableControlExperiment({
    required this.id,
    required this.safety,
    required this.factors,
    required this.varied,
    required this.expectedResult,
    required this.explain,
  });

  factory VariableControlExperiment.fromJson(Map<String, dynamic> m) {
    final factors = _list(m, 'factors').cast<String>();
    final varied = _str(m, 'varied');
    if (!factors.contains(varied)) {
      throw const FormatException('varied 必须在 factors 中');
    }
    return VariableControlExperiment(
      id: _str(m, 'id'),
      safety: (m['safety'] as String?) ?? '',
      factors: factors,
      varied: varied,
      expectedResult: _str(m, 'expectedResult'),
      explain: _str(m, 'explain'),
    );
  }

  final String id;
  final String safety;
  final List<String> factors;

  /// 应当唯一改变的因素。
  final String varied;
  final String expectedResult;
  final String explain;

  /// 判定：[changed] 是学生设为「改变」的因素集合。
  /// 返回 null 表示合格；否则返回错误说明（「你同时改变了 A 和 B」）。
  String? judge(Set<String> changed) {
    if (changed.length == 1 && changed.first == varied) return null;
    if (changed.isEmpty) return '没有改变任何因素，无法比较。需要改变：$varied';
    if (changed.length > 1) {
      return '你同时改变了 ${changed.join(' 和 ')}，无法判断是哪一个起作用。';
    }
    return '本次应只改变 $varied，而不是 ${changed.first}。';
  }
}

/// 热点在示意图上的区域，坐标为 0–1 的相对值（C-R6）。
class HotspotRect {
  const HotspotRect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  factory HotspotRect.fromJson(Map<String, dynamic> m) {
    double n(String k) {
      final v = m[k];
      if (v is! num) throw FormatException('rect.$k 必须是数字');
      return v.toDouble();
    }

    final r = HotspotRect(x: n('x'), y: n('y'), w: n('w'), h: n('h'));
    if (r.w <= 0 ||
        r.h <= 0 ||
        r.x < 0 ||
        r.y < 0 ||
        r.x + r.w > 1.0001 ||
        r.y + r.h > 1.0001) {
      throw const FormatException('rect 必须落在 0–1 范围内');
    }
    return r;
  }

  final double x;
  final double y;
  final double w;
  final double h;
}

/// 找错热点（X4-1）。rect、fixSceneKey 可选：缺失时页面用列表式热点回退。
class Hotspot {
  const Hotspot({
    required this.id,
    required this.label,
    required this.isError,
    required this.explain,
    this.rect,
    this.fixSceneKey,
  });

  factory Hotspot.fromJson(Map<String, dynamic> m) {
    final e = m['isError'];
    if (e is! bool) throw const FormatException('isError 必须是布尔值');
    return Hotspot(
      id: _str(m, 'id'),
      label: _str(m, 'label'),
      isError: e,
      explain: _str(m, 'explain'),
      rect: m['rect'] == null ? null : HotspotRect.fromJson(_obj(m['rect'])),
      fixSceneKey: m['fixSceneKey'] as String?,
    );
  }

  final String id;
  final String label;
  final bool isError;
  final String explain;
  final HotspotRect? rect;
  final String? fixSceneKey;
}

class SpotErrorExperiment {
  const SpotErrorExperiment({
    required this.id,
    required this.safety,
    required this.hotspots,
    this.figure,
    this.title,
    this.fix,
  });

  factory SpotErrorExperiment.fromJson(Map<String, dynamic> m) {
    final spots = _list(
      m,
      'hotspots',
    ).map((e) => Hotspot.fromJson(_obj(e))).toList();
    if (!spots.any((h) => h.isError)) {
      throw const FormatException('hotspots 至少有一个错误处');
    }
    if (spots.map((h) => h.id).toSet().length != spots.length) {
      throw const FormatException('hotspots 的 id 必须唯一');
    }
    return SpotErrorExperiment(
      id: _str(m, 'id'),
      safety: (m['safety'] as String?) ?? '',
      hotspots: spots,
      figure: m['figure'] as String?,
      title: m['title'] as String?,
      fix: m['fix'] == null ? null : FixSetup.fromJson(_obj(m['fix'])),
    );
  }

  final String id;
  final String safety;
  final List<Hotspot> hotspots;

  /// 有此项时入口走「动手改装置」页（[FixSetup]），没有时走点热点的查错页。
  final FixSetup? fix;

  /// 装置图（相对本册资源根的 SVG 路径，如 images/spot/u4_filter.svg）；热点按它的比例叠放。
  final String? figure;

  /// 入口上的名称（如「过滤装置」）；缺省时用「找出装置里的错误」，不露内部编号。
  final String? title;

  int get errorCount => hotspots.where((h) => h.isError).length;

  /// 所有热点都带 rect 时用示意图式作答，否则回退列表式。
  bool get hasStage => hotspots.every((h) => h.rect != null);
}

/// 动手改装置：给一套装错的装置，每个部件有几种摆法，学生自己改，再「开始」看结果。
/// 全部是数据：图层是同一比例的 SVG（base 打底，部件按所选摆法叠一层），换装置只换数据。
class FixSetup {
  const FixSetup({
    required this.base,
    required this.parts,
    required this.successLayer,
    required this.successNote,
    required this.startLabel,
    this.pour,
  });

  factory FixSetup.fromJson(Map<String, dynamic> m) {
    final parts = _list(
      m,
      'parts',
    ).map((e) => FixPart.fromJson(_obj(e))).toList();
    if (parts.map((p) => p.id).toSet().length != parts.length) {
      throw const FormatException('parts 的 id 必须唯一');
    }
    if (!parts.any((p) => !p.states[p.start].correct)) {
      throw const FormatException('至少有一个部件起始摆法是错的');
    }
    final ok = _obj(m['success']);
    return FixSetup(
      base: _str(m, 'base'),
      parts: parts,
      successLayer: _str(ok, 'layer'),
      successNote: _str(ok, 'note'),
      startLabel: (m['startLabel'] as String?) ?? '开始',
      pour: m['pour'] == null ? null : FixPour.fromJson(_obj(m['pour'])),
    );
  }

  /// 打底图层（相对本册资源根的 SVG）。
  final String base;
  final List<FixPart> parts;

  /// 全部改对后叠加的图层与说明。
  final String successLayer;
  final String successNote;
  final String startLabel;

  /// 改对装置后的「倒液体」环节；没有时改对后直接成功。
  final FixPour? pour;
}

/// 倒液体环节（坐标都是图上 0–100 的比例坐标）：按住按钮沿玻璃棒倒，液面升到滤纸边缘以上就溢出；
/// 松手液体慢慢滤下去，滤液攒够就完成。速度可由数据调整。
class FixPour {
  const FixPour({
    required this.intro,
    required this.button,
    required this.streamFrom,
    required this.streamTo,
    required this.rimY,
    required this.bottomY,
    required this.edgeY,
    required this.coneTop,
    required this.coneBottom,
    required this.beakerX1,
    required this.beakerX2,
    required this.beakerBottom,
    required this.beakerTop,
    required this.overflowNote,
    this.partialNote,
    required this.hideParts,
    required this.pourRate,
    required this.drainRate,
  });

  factory FixPour.fromJson(Map<String, dynamic> m) {
    List<double> pair(String k) {
      final o = _obj(m[k]);
      return [(o['x'] as num).toDouble(), (o['y'] as num).toDouble()];
    }

    double n(String k) => (m[k] as num).toDouble();
    List<double> span(String k) {
      final o = _obj(m[k]);
      return [(o['x1'] as num).toDouble(), (o['x2'] as num).toDouble()];
    }

    final from = pair('streamFrom');
    final to = pair('streamTo');
    final top = span('coneTop');
    final bottom = span('coneBottom');
    final rim = n('rimY');
    final bot = n('bottomY');
    final edge = n('edgeY');
    if (!(rim < edge && edge < bot)) {
      throw const FormatException('rimY < edgeY < bottomY');
    }
    return FixPour(
      intro: _str(m, 'intro'),
      button: _str(m, 'button'),
      streamFrom: Offset2(from[0], from[1]),
      streamTo: Offset2(to[0], to[1]),
      rimY: rim,
      bottomY: bot,
      edgeY: edge,
      coneTop: top,
      coneBottom: bottom,
      beakerX1: n('beakerX1'),
      beakerX2: n('beakerX2'),
      beakerBottom: n('beakerBottom'),
      beakerTop: n('beakerTop'),
      overflowNote: _str(m, 'overflowNote'),
      partialNote: m['partialNote'] as String?,
      hideParts: ((m['hideParts'] as List?) ?? const []).cast<String>(),
      pourRate: (m['pourRate'] as num?)?.toDouble() ?? 0.9,
      drainRate: (m['drainRate'] as num?)?.toDouble() ?? 0.25,
    );
  }

  final String intro;
  final String button;
  final Offset2 streamFrom;
  final Offset2 streamTo;

  /// 漏斗口、滤纸边缘、漏斗底的 y 坐标。
  final double rimY;
  final double edgeY;
  final double bottomY;

  /// 漏斗内腔在 rimY 与 bottomY 两处的左右 x 范围（[x1, x2]），中间线性插值。
  final List<double> coneTop;
  final List<double> coneBottom;
  final double beakerX1;
  final double beakerX2;
  final double beakerBottom;
  final double beakerTop;
  final String overflowNote;

  /// 倒完但溢出过时的完成说明；缺省用成功说明。
  final String? partialNote;

  /// 倒液体时不画的部件图层（它们的静态液面由本环节动态画出）。
  final List<String> hideParts;
  final double pourRate;
  final double drainRate;
}

/// 轻量二维点（模型层不依赖 Flutter 的 Offset）。
class Offset2 {
  const Offset2(this.x, this.y);
  final double x;
  final double y;
}

class FixPart {
  const FixPart({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    required this.states,
    required this.start,
  });

  factory FixPart.fromJson(Map<String, dynamic> m) {
    final states = _list(
      m,
      'states',
    ).map((e) => FixState.fromJson(_obj(e))).toList();
    if (states.length < 2) throw const FormatException('每个部件至少两种摆法');
    if (states.where((s) => s.correct).length != 1) {
      throw const FormatException('每个部件必须恰有一种正确摆法');
    }
    final at = _obj(m['at']);
    final start = (m['start'] as int?) ?? states.indexWhere((s) => !s.correct);
    if (start < 0 || start >= states.length) {
      throw const FormatException('start 越界');
    }
    return FixPart(
      id: _str(m, 'id'),
      label: _str(m, 'label'),
      x: (at['x'] as num).toDouble(),
      y: (at['y'] as num).toDouble(),
      states: states,
      start: start,
    );
  }

  final String id;
  final String label;

  /// 标记圆点在图上的位置（0–1 比例）。
  final double x;
  final double y;
  final List<FixState> states;
  final int start;

  FixState get right => states.firstWhere((s) => s.correct);
}

class FixState {
  const FixState({
    required this.label,
    required this.layer,
    required this.correct,
    required this.why,
    this.effect,
    this.effectAnim = 'fade',
    this.effectX = 0.5,
    this.effectY = 0.5,
  });

  factory FixState.fromJson(Map<String, dynamic> m) {
    final origin = m['effectOrigin'] is Map<String, dynamic>
        ? m['effectOrigin'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return FixState(
      label: _str(m, 'label'),
      layer: _str(m, 'layer'),
      correct: m['correct'] == true,
      why: _str(m, 'why'),
      effect: m['effect'] as String?,
      effectAnim: (m['effectAnim'] as String?) ?? 'fade',
      effectX: (origin['x'] as num?)?.toDouble() ?? 0.5,
      effectY: (origin['y'] as num?)?.toDouble() ?? 0.5,
    );
  }

  final String label;
  final String layer;
  final bool correct;

  /// 错的摆法：开始后会出什么问题；对的摆法：为什么要这样放（课本要点）。
  final String why;

  /// 开始后错误摆法叠加的后果图层（如滤纸破、液体溅出、滤液浑浊）。
  final String? effect;

  /// 后果出现的方式：rise 从下往上涨起来；burst 从 effectOrigin 处放大扩散；fade 渐显。
  final String effectAnim;
  final double effectX;
  final double effectY;
}

/// 选择检验方法（X6-2）：单选题，答案为 options 的下标。
class ChoiceExperiment {
  const ChoiceExperiment({
    required this.id,
    required this.unit,
    required this.safety,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explain,
    required this.source,
  });

  factory ChoiceExperiment.fromJson(
    Map<String, dynamic> m, {
    SlotBalancer? balancer,
  }) {
    final options = _list(m, 'options').cast<String>();
    final answer = m['answer'];
    if (options.length < 2 ||
        answer is! int ||
        answer < 0 ||
        answer >= options.length) {
      throw const FormatException('answer 必须是 options 的下标，且选项不少于 2 个');
    }
    final id = _str(m, 'id');
    final sh = balancer == null
        ? shuffleOptions(id, options, answer)
        : placeOptions(id, options, answer, balancer.next(options.length));
    return ChoiceExperiment(
      id: id,
      unit: _str(m, 'unit'),
      safety: (m['safety'] as String?) ?? '',
      question: _str(m, 'question'),
      options: sh.options,
      answerIndex: sh.answerIndex,
      explain: _str(m, 'explain'),
      source: _str(m, 'source'),
    );
  }

  final String id;
  final String unit;
  final String safety;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explain;
  final String source;

  bool isCorrect(int selected) => selected == answerIndex;
}

/// 配对（X7-2）：左项与右项一一对应。
class MatchExperiment {
  const MatchExperiment({
    required this.id,
    required this.unit,
    required this.safety,
    required this.prompt,
    required this.lefts,
    required this.rights,
    required this.explain,
    required this.source,
  });

  factory MatchExperiment.fromJson(Map<String, dynamic> m) {
    final pairs = _list(m, 'pairs').map(_obj).toList();
    if (pairs.length < 2) throw const FormatException('pairs 至少 2 对');
    final lefts = pairs.map((e) => _str(e, 'left')).toList();
    final rights = pairs.map((e) => _str(e, 'right')).toList();
    if (lefts.toSet().length != lefts.length ||
        rights.toSet().length != rights.length) {
      throw const FormatException('配对两侧不得重复');
    }
    return MatchExperiment(
      id: _str(m, 'id'),
      unit: _str(m, 'unit'),
      safety: (m['safety'] as String?) ?? '',
      prompt: _str(m, 'prompt'),
      lefts: lefts,
      rights: rights,
      explain: _str(m, 'explain'),
      source: _str(m, 'source'),
    );
  }

  final String id;
  final String unit;
  final String safety;
  final String prompt;

  /// lefts[i] 对应 rights[i]。
  final List<String> lefts;
  final List<String> rights;
  final String explain;
  final String source;

  /// [chosen][i] 是学生为 lefts[i] 选的右项下标；全部正确返回 true。
  bool judge(List<int> chosen) =>
      chosen.length == lefts.length &&
      List.generate(lefts.length, (i) => chosen[i] == i).every((e) => e);
}

/// 一个单元的实验数据文件。
class ExperimentSet {
  const ExperimentSet({
    required this.predictions,
    required this.variableControls,
    required this.spotErrors,
    this.choices = const [],
    this.matches = const [],
  });

  final List<ChoiceExperiment> choices;
  final List<MatchExperiment> matches;

  final List<PredictionExperiment> predictions;
  final List<VariableControlExperiment> variableControls;
  final List<SpotErrorExperiment> spotErrors;
}

/// 解析实验数据文本；格式不合法时抛出 FormatException，id 全局唯一。
ExperimentSet parseExperimentSet(String raw) {
  final root = _obj(jsonDecode(raw));
  List<T> read<T>(String key, T Function(Map<String, dynamic>) f) {
    final v = root[key];
    if (v == null) return const [];
    if (v is! List) throw FormatException('$key 必须是数组');
    return v.map((e) => f(_obj(e))).toList();
  }

  // C-IN-70：预测题与选择题各用一个位置均衡器（按文件）。
  final predBalancer = SlotBalancer();
  final choiceBalancer = SlotBalancer(1);
  final set = ExperimentSet(
    predictions: read(
      'predictions',
      (m) => PredictionExperiment.fromJson(m, balancer: predBalancer),
    ),
    variableControls: read(
      'variableControls',
      VariableControlExperiment.fromJson,
    ),
    spotErrors: read('spotErrors', SpotErrorExperiment.fromJson),
    choices: read(
      'choices',
      (m) => ChoiceExperiment.fromJson(m, balancer: choiceBalancer),
    ),
    matches: read('matches', MatchExperiment.fromJson),
  );
  final ids = <String>[
    ...set.predictions.map((e) => e.id),
    ...set.variableControls.map((e) => e.id),
    ...set.spotErrors.map((e) => e.id),
    ...set.choices.map((e) => e.id),
    ...set.matches.map((e) => e.id),
  ];
  if (ids.isEmpty) throw const FormatException('至少包含一个实验');
  if (ids.toSet().length != ids.length) {
    throw const FormatException('实验 id 重复');
  }
  return set;
}
