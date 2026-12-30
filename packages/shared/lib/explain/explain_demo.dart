/// 互动演示模板库（S-63-c，0082）：新课只填数据，不新增专用页面。
/// 模板名与数据字段是对外约定，改名视为新模板。
library explain_demo;

import 'package:material_ui/material_ui.dart';

import '../widgets/lx_ui.dart';
import '../widgets/ui_kit.dart';
import 'explain.dart';

/// 模板名。
class ExplainTemplates {
  const ExplainTemplates._();

  /// 拖动改参数观察变化。
  /// data：`{label, unit?, min, max, step?, initial?, readouts:[{label, expr, unit?}]}`；
  /// expr 只支持 `x`、数字、`+ - * /`、括号（见 [evalExplainExpr]）。
  static const dragParam = 'drag_param';

  /// 分步演示。data：`{steps:[{title, text}]}`
  static const stepThrough = 'step_through';

  /// 对比切换。data：`{a:{label, text}, b:{label, text}}`
  static const compare = 'compare';

  /// 点选：一组可点的选项，点后即时给出对错与说明，点对后算完成（S-76-n）。
  /// data：`{prompt, choices:[{label, correct?, note?}]}`；至少一个 correct 为 true。
  static const tapChoices = 'tap_choices';

  static const all = [dragParam, stepThrough, compare, tapChoices];
}

/// 校验演示数据；返回错误列表，空表示通过。供各科数据校验与运行时兜底共用。
List<String> validateExplainDemo(ExplainDemoSpec spec) {
  final d = spec.data;
  final errs = <String>[];
  bool str(Object? v) => v is String && v.trim().isNotEmpty;
  switch (spec.template) {
    case ExplainTemplates.dragParam:
      if (!str(d['label'])) errs.add('label 缺失');
      final min = d['min'], max = d['max'];
      if (min is! num || max is! num || min >= max) errs.add('min/max 不合法');
      final init = d['initial'];
      if (init != null && init is! num) errs.add('initial 不合法');
      final r = d['readouts'];
      if (r is! List || r.isEmpty) {
        errs.add('readouts 缺失');
      } else {
        for (final e in r) {
          if (e is! Map || !str(e['label']) || !str(e['expr'])) {
            errs.add('readout 不完整');
          } else if (evalExplainExpr(e['expr'] as String, 1) == null) {
            errs.add('表达式不合法：${e['expr']}');
          }
        }
      }
    case ExplainTemplates.stepThrough:
      final s = d['steps'];
      if (s is! List || s.isEmpty) {
        errs.add('steps 缺失');
      } else if (s
          .any((e) => e is! Map || !str(e['title']) || !str(e['text']))) {
        errs.add('step 不完整');
      }
    case ExplainTemplates.compare:
      for (final k in ['a', 'b']) {
        final v = d[k];
        if (v is! Map || !str(v['label']) || !str(v['text'])) {
          errs.add('$k 不完整');
        }
      }
    case ExplainTemplates.tapChoices:
      if (!str(d['prompt'])) errs.add('prompt 缺失');
      final c = d['choices'];
      if (c is! List || c.length < 2) {
        errs.add('choices 至少两项');
      } else {
        if (c.any((e) => e is! Map || !str(e['label']))) {
          errs.add('choice 不完整');
        } else if (!c.any((e) => (e as Map)['correct'] == true)) {
          errs.add('choices 缺正确项');
        }
      }
    default:
      errs.add('未知模板：${spec.template}');
  }
  return errs;
}

/// 极简算式求值（+ - * / 括号、变量 x）。不合法返回 null。不执行任何代码。
double? evalExplainExpr(String src, double x) {
  final p = _Parser(src, x);
  try {
    final v = p.parseExpr();
    if (!p.atEnd) return null;
    return v.isFinite ? v : null;
  } catch (_) {
    return null;
  }
}

class _Parser {
  _Parser(this.s, this.x);
  final String s;
  final double x;
  int i = 0;

  bool get atEnd {
    _ws();
    return i >= s.length;
  }

  void _ws() {
    while (i < s.length && s[i] == ' ') {
      i++;
    }
  }

  double parseExpr() {
    var v = _term();
    while (true) {
      _ws();
      if (i < s.length && (s[i] == '+' || s[i] == '-')) {
        final op = s[i++];
        final r = _term();
        v = op == '+' ? v + r : v - r;
      } else {
        return v;
      }
    }
  }

  double _term() {
    var v = _factor();
    while (true) {
      _ws();
      if (i < s.length && (s[i] == '*' || s[i] == '/')) {
        final op = s[i++];
        final r = _factor();
        v = op == '*' ? v * r : v / r;
      } else {
        return v;
      }
    }
  }

  double _factor() {
    _ws();
    if (i >= s.length) throw const FormatException('end');
    final c = s[i];
    if (c == '-') {
      i++;
      return -_factor();
    }
    if (c == '(') {
      i++;
      final v = parseExpr();
      _ws();
      if (i >= s.length || s[i] != ')') throw const FormatException(')');
      i++;
      return v;
    }
    if (c == 'x') {
      i++;
      return x;
    }
    final m = RegExp(r'\d+(\.\d+)?').matchAsPrefix(s, i);
    if (m == null) throw const FormatException('num');
    i = m.end;
    return double.parse(m.group(0)!);
  }
}

String _num(double v) {
  final r = double.parse(v.toStringAsFixed(2));
  return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toString();
}

/// 按模板名渲染互动演示。数据不合法或模板未知时显示 [fallback]（默认不占位）。
class ExplainDemoView extends StatelessWidget {
  const ExplainDemoView({
    super.key,
    required this.spec,
    this.fallback,
    this.onNext,
    this.onCorrect,
    this.stepPrevLabel = '上一步',
    this.stepNextLabel = '下一步',
  });
  final ExplainDemoSpec spec;

  /// 分步演示（stepThrough）里自带的前后按钮文字。嵌在带「上一屏/下一屏」的学习页时，
  /// 由接入方改成不同的词，避免两排按钮叠在一起点错。
  final String stepPrevLabel;
  final String stepNextLabel;
  final Widget? fallback;

  /// 可点选模板做对后出现「下一步」按钮，点了触发（S-76-p）。不传则只显示「完成」文字。
  final VoidCallback? onNext;

  /// 可点选模板做对时通知一次（播放器据此收起重复的「学会了」入口）。
  final VoidCallback? onCorrect;

  @override
  Widget build(BuildContext context) {
    final fb = fallback ?? const SizedBox.shrink();
    if (validateExplainDemo(spec).isNotEmpty) return fb;
    switch (spec.template) {
      case ExplainTemplates.dragParam:
        return _DragParamDemo(data: spec.data);
      case ExplainTemplates.stepThrough:
        return _StepDemo(
            data: spec.data, prevLabel: stepPrevLabel, nextLabel: stepNextLabel);
      case ExplainTemplates.compare:
        return _CompareDemo(data: spec.data);
      case ExplainTemplates.tapChoices:
        return _TapChoicesDemo(
            data: spec.data, onNext: onNext, onCorrect: onCorrect);
    }
    return fb;
  }
}

class _DemoBox extends StatelessWidget {
  const _DemoBox({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: LxColors.explainBg,
          borderRadius: BorderRadius.circular(UiTokens.cardRadius),
        ),
        child: child,
      );
}

class _DragParamDemo extends StatefulWidget {
  const _DragParamDemo({required this.data});
  final Map<String, dynamic> data;
  @override
  State<_DragParamDemo> createState() => _DragParamDemoState();
}

class _DragParamDemoState extends State<_DragParamDemo> {
  late double _x;
  double get _min => (widget.data['min'] as num).toDouble();
  double get _max => (widget.data['max'] as num).toDouble();

  @override
  void initState() {
    super.initState();
    final init = (widget.data['initial'] as num?) ?? widget.data['min'] as num;
    _x = init.toDouble().clamp(_min, _max).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final step = (d['step'] as num?)?.toDouble();
    final divisions =
        step == null || step <= 0 ? null : ((_max - _min) / step).round();
    final unit = (d['unit'] as String?) ?? '';
    return _DemoBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${d['label']}：${_num(_x)}$unit',
            key: const Key('explainParamValue'),
            style: const TextStyle(fontSize: 18, color: LxColors.text)),
        Slider(
          key: const Key('explainParamSlider'),
          value: _x,
          min: _min,
          max: _max,
          divisions: divisions == 0 ? null : divisions,
          onChanged: (v) => setState(() => _x = v),
        ),
        for (final r in (d['readouts'] as List).cast<Map>())
          Text(
              '${r['label']}：${_num(evalExplainExpr(r['expr'] as String, _x) ?? 0)}${(r['unit'] as String?) ?? ''}',
              style: const TextStyle(
                  fontSize: UiTokens.bodyFont, color: LxColors.textSecondary)),
      ]),
    );
  }
}

class _StepDemo extends StatefulWidget {
  const _StepDemo(
      {required this.data, required this.prevLabel, required this.nextLabel});
  final Map<String, dynamic> data;
  final String prevLabel;
  final String nextLabel;
  @override
  State<_StepDemo> createState() => _StepDemoState();
}

class _StepDemoState extends State<_StepDemo> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final steps = (widget.data['steps'] as List).cast<Map>();
    final s = steps[_i];
    return _DemoBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('第 ${_i + 1} 步 / 共 ${steps.length} 步',
            style: const TextStyle(color: LxColors.textSecondary)),
        Text('${s['title']}',
            key: const Key('explainStepTitle'),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: LxColors.text)),
        Text('${s['text']}',
            style: const TextStyle(fontSize: UiTokens.bodyFont)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: LxButton.secondary(
                  label: widget.prevLabel,
                  onPressed: _i == 0 ? null : () => setState(() => _i--))),
          const SizedBox(width: 8),
          Expanded(
              child: LxButton.primary(
                  label: widget.nextLabel,
                  onPressed: _i == steps.length - 1
                      ? null
                      : () => setState(() => _i++))),
        ]),
      ]),
    );
  }
}

class _CompareDemo extends StatefulWidget {
  const _CompareDemo({required this.data});
  final Map<String, dynamic> data;
  @override
  State<_CompareDemo> createState() => _CompareDemoState();
}

class _CompareDemoState extends State<_CompareDemo> {
  bool _showA = true;
  @override
  Widget build(BuildContext context) {
    final a = widget.data['a'] as Map, b = widget.data['b'] as Map;
    final cur = _showA ? a : b;
    return _DemoBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: _showA
                  ? LxButton.primary(label: '${a['label']}', onPressed: () {})
                  : LxButton.secondary(
                      label: '${a['label']}',
                      onPressed: () => setState(() => _showA = true))),
          const SizedBox(width: 8),
          Expanded(
              child: !_showA
                  ? LxButton.primary(label: '${b['label']}', onPressed: () {})
                  : LxButton.secondary(
                      label: '${b['label']}',
                      onPressed: () => setState(() => _showA = false))),
        ]),
        const SizedBox(height: 8),
        Text('${cur['text']}',
            key: const Key('explainCompareText'),
            style: const TextStyle(fontSize: UiTokens.bodyFont)),
      ]),
    );
  }
}

class _TapChoicesDemo extends StatefulWidget {
  const _TapChoicesDemo({required this.data, this.onNext, this.onCorrect});
  final Map<String, dynamic> data;
  final VoidCallback? onNext;
  final VoidCallback? onCorrect;
  @override
  State<_TapChoicesDemo> createState() => _TapChoicesDemoState();
}

class _TapChoicesDemoState extends State<_TapChoicesDemo> {
  int? _picked;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final choices = (widget.data['choices'] as List).cast<Map>();
    final picked = _picked == null ? null : choices[_picked!];
    final ok = picked != null && picked['correct'] == true;
    final note = picked == null ? null : picked['note'] as String?;
    return _DemoBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.data['prompt']}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < choices.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ConstrainedBox(
                // 触控区不小于 48 高
                constraints: const BoxConstraints(minHeight: 48),
                child: SizedBox(
                  width: double.infinity,
                  child: _picked == i
                      ? LxButton.primary(
                          key: Key('explainTapChoice$i'),
                          label: '${choices[i]['label']}',
                          onPressed: () {},
                        )
                      : LxButton.secondary(
                          key: Key('explainTapChoice$i'),
                          label: '${choices[i]['label']}',
                          onPressed: () => setState(() {
                            _picked = i;
                            if (choices[i]['correct'] == true && !_done) {
                              _done = true;
                              widget.onCorrect?.call();
                            }
                          }),
                        ),
                ),
              ),
            ),
          if (picked != null)
            Text(
              ok ? '答对了！${note ?? ''}' : '再想想。${note ?? ''}',
              key: const Key('explainTapFeedback'),
              style: TextStyle(
                fontSize: UiTokens.bodyFont,
                color: ok ? LxColors.text : LxColors.textSecondary,
              ),
            ),
          if (_done && widget.onNext != null) ...[
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: SizedBox(
                width: double.infinity,
                child: LxButton.primary(
                  key: const Key('explainTapNext'),
                  label: '下一步',
                  onPressed: widget.onNext,
                ),
              ),
            ),
          ] else if (_done)
            const Text(
              '完成',
              key: Key('explainTapDone'),
              style: TextStyle(color: LxColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
