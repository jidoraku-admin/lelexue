// 工具界面（MA-40-a，#3；依据 docs/product/math-tools-unlock-design.md 第二节）。
// 6 件工具只做辅助：不显示答案、不判断对错、不影响掌握度与经验、不处理个人信息。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:shared/widgets/widgets.dart'
    show LxButton, LxCard, LxColors, LxEmptyState, LxTheme;

import '../feedback/math_feedback.dart';
import '../layout/math_layout.dart' show mathAppBar;
import '../units/unit_manifest.dart';

/// 工具页：按工具编号分派到对应界面。
class ToolPage extends StatelessWidget {
  const ToolPage({
    super.key,
    required this.tool,
    this.masteredNames = const [],
  });

  final ToolSpec tool;

  /// 回看册用：本人已掌握知识点名称（只有名称）。
  final List<String> masteredNames;

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (tool.id) {
      'tool-u02-order' => const OrderPen(),
      'tool-u03-ruler' => const RulerTool(),
      'tool-u04-grid' => const PlaceValueGrid(),
      'tool-u05-corner' => const CornerCard(),
      'tool-u06-fraction' => const FractionStrip(),
      'tool-u07-review' => ReviewBook(names: masteredNames),
      _ => const Center(child: Text('这件工具还在路上')),
    };
    return Scaffold(
      appBar: mathAppBar(
        tool.name,
        actions: [MathFeedback.forGame(gameId: tool.id)],
      ),
      body: Padding(padding: const EdgeInsets.all(16), child: body),
    );
  }
}

/// 算序笔：点算式里的符号，标上「先算」序号；再点取消。不判断对错。
class OrderPen extends StatefulWidget {
  const OrderPen({super.key});
  @override
  State<OrderPen> createState() => _OrderPenState();
}

class _OrderPenState extends State<OrderPen> {
  static const ops = ['＋', '×', '－', '÷'];
  final List<int> _marked = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('视视：点一点，自己决定先算哪一步。'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          children: [
            for (var i = 0; i < ops.length; i++)
              ChoiceChip(
                key: Key('order-op-$i'),
                backgroundColor: const Color(0xFFFFFFFF),
                selectedColor: LxColors.explainBg,
                side: const BorderSide(color: LxColors.outline, width: 1.5),
                showCheckmark: false,
                label: Text(
                  _marked.contains(i)
                      ? '${ops[i]} 第${_marked.indexOf(i) + 1}步'
                      : ops[i],
                ),
                selected: _marked.contains(i),
                onSelected: (_) => setState(
                  () =>
                      _marked.contains(i) ? _marked.remove(i) : _marked.add(i),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// 毫米换成「a 厘米 b 毫米」，课本只用这种写法，不出现小数（b 为 0 时只写 a 厘米）。
String rulerCmText(int mm) {
  final a = mm ~/ 10, b = mm % 10;
  if (a == 0) return '$b 毫米';
  return b == 0 ? '$a 厘米' : '$a 厘米 $b 毫米';
}

/// 毫米换成「a 分米 b 厘米」，不出现小数点。
String rulerDmText(int mm) {
  final cm = mm ~/ 10;
  final a = cm ~/ 10, b = cm % 10;
  if (a == 0) return b == 0 ? '不到 1 厘米' : '$b 厘米';
  return b == 0 ? '$a 分米' : '$a 分米 $b 厘米';
}

/// 刻度尺：拖动滑块，对照毫米、厘米、分米的刻度；只显示对照，不给换算题答案。
class RulerTool extends StatefulWidget {
  const RulerTool({super.key});
  @override
  State<RulerTool> createState() => _RulerToolState();
}

class _RulerToolState extends State<RulerTool> {
  double _mm = 10;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('视视：拖一拖，看看同一段长度的不同刻度。'),
        Slider(
          key: const Key('ruler-slider'),
          value: _mm,
          min: 0,
          max: 100,
          divisions: 100,
          onChanged: (v) => setState(() => _mm = v),
        ),
        Text('${_mm.round()} 毫米', key: const Key('ruler-mm')),
        Text(rulerCmText(_mm.round()), key: const Key('ruler-cm')),
        Text(rulerDmText(_mm.round()), key: const Key('ruler-dm')),
      ],
    );
  }
}

/// 视觉 v2 输入框：白底圆角描边（v2 令牌），聚焦时品牌色，不用默认下划线。
InputDecoration _mathCellDecoration(String label) {
  OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(LxTheme.cardRadius / 2),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    labelText: label,
    counterText: '',
    filled: true,
    fillColor: const Color(0xFFFFFFFF),
    enabledBorder: border(LxColors.outline, 1.5),
    focusedBorder: border(LxColors.brandAccent, 2),
  );
}

/// 竖式格：按数位对齐的空格，学生自己填；不自动计算。
class PlaceValueGrid extends StatefulWidget {
  const PlaceValueGrid({super.key});
  @override
  State<PlaceValueGrid> createState() => _PlaceValueGridState();
}

class _PlaceValueGridState extends State<PlaceValueGrid> {
  static const _heads = ['千位', '百位', '十位', '个位'];
  static const _examples = [(358, 267), (1246, 538), (479, 365)];
  int _ex = 0;
  late List<TextEditingController> _ctrls = _newCtrls();
  String _msg = '视视：先从个位加起，满十向前一位进 1。把得数按数位填进格子。';
  bool _done = false;

  List<TextEditingController> _newCtrls() =>
      List.generate(4, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  List<int> _digits(int n) =>
      n.toString().padLeft(4, '0').split('').map(int.parse).toList();

  void _check() {
    final (a, b) = _examples[_ex];
    final want = _digits(a + b);
    final got = [for (final c in _ctrls) c.text.trim()];
    if (got.any((t) => t.isEmpty)) {
      // 前导零位允许留空：把空格当作 0 仅限最高位为 0 的格子。
      for (var i = 0; i < 4; i++) {
        if (got[i].isEmpty &&
            !(want[i] == 0 && want.take(i + 1).every((d) => d == 0))) {
          setState(() => _msg = '视视：${_heads[i]}的格子还空着，先把它填上。');
          return;
        }
      }
    }
    // 从个位向高位找第一处不对的数位（竖式从个位算起），只提示方法，不报答案。
    for (var i = 3; i >= 0; i--) {
      final lead = want.take(i + 1).every((d) => d == 0);
      final ok = got[i].isEmpty ? lead : int.tryParse(got[i]) == want[i];
      if (!ok) {
        final da = _digits(a)[i], db = _digits(b)[i];
        setState(() {
          _done = false;
          _msg =
              '视视：${_heads[i]}再算一算——这一位上是 $da 和 $db 相加，'
              '别忘了加上低位进来的 1（如果有）。';
        });
        return;
      }
    }
    setState(() {
      _done = true;
      _msg = '视视：太棒了！每一位都对齐了，竖式完成！';
    });
  }

  void _next() {
    for (final c in _ctrls) {
      c.dispose();
    }
    setState(() {
      _ex = (_ex + 1) % _examples.length;
      _ctrls = _newCtrls();
      _done = false;
      _msg = '视视：换一道。先从个位加起，满十向前一位进 1。';
    });
  }

  @override
  Widget build(BuildContext context) {
    final (a, b) = _examples[_ex];
    final da = _digits(a), db = _digits(b);
    String cell(List<int> d, int i) =>
        d.take(i + 1).every((x) => x == 0) ? '' : '${d[i]}';
    Widget fixedCell(String t) => Expanded(
      child: Container(
        height: 56,
        margin: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: LxColors.outline.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(LxTheme.cardRadius / 2),
        ),
        child: Text(t, style: const TextStyle(fontSize: 26)),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: LxCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('例题：$a + $b = ?', key: const Key('grid-question')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final h in _heads)
                      Expanded(child: Center(child: Text(h))),
                  ],
                ),
                Row(
                  children: [
                    for (var i = 0; i < 4; i++) fixedCell(cell(da, i)),
                  ],
                ),
                Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      fixedCell(
                        cell(db, i).isEmpty && i == 0 ? '+' : cell(db, i),
                      ),
                  ],
                ),
                const Divider(thickness: 2),
                Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: TextField(
                            key: Key('grid-cell-$i'),
                            controller: _ctrls[i],
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 26),
                            decoration: _mathCellDecoration(_heads[i]),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_msg, key: const Key('grid-msg')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  children: [
                    LxButton.primary(
                      key: const Key('grid-check'),
                      onPressed: _check,
                      label: '核对',
                      expand: false,
                    ),
                    if (_done)
                      OutlinedButton(
                        key: const Key('grid-next'),
                        onPressed: _next,
                        child: const Text('换一题'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 角卡：拖动滑块转动角卡张开的大小；不报角的类别。
class CornerCard extends StatefulWidget {
  const CornerCard({super.key});
  @override
  State<CornerCard> createState() => _CornerCardState();
}

class _CornerCardState extends State<CornerCard> {
  double _deg = 45;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('视视：转动角卡，去和要比的角叠一叠。'),
        SizedBox(
          height: 160,
          width: double.infinity,
          child: CustomPaint(
            key: const Key('corner-paint'),
            painter: _CornerPainter(_deg),
          ),
        ),
        Slider(
          key: const Key('corner-slider'),
          value: _deg,
          min: 0,
          max: 180,
          onChanged: (v) => setState(() => _deg = v),
        ),
      ],
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter(this.deg);
  final double deg;
  @override
  void paint(Canvas canvas, Size size) {
    final o = Offset(20, size.height - 10);
    final p = Paint()
      ..strokeWidth = 3
      ..color = LxColors.brandEdge;
    canvas.drawLine(o, o + const Offset(120, 0), p);
    final r = deg * math.pi / 180;
    canvas.drawLine(o, o + Offset(120 * math.cos(r), -120 * math.sin(r)), p);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.deg != deg;
}

/// 分块条：把条平均分成 N 份，点格子涂色，显示份数与涂色份数；不写分数。
class FractionStrip extends StatefulWidget {
  const FractionStrip({super.key});
  @override
  State<FractionStrip> createState() => _FractionStripState();
}

class _FractionStripState extends State<FractionStrip> {
  int _parts = 4;
  final Set<int> _filled = {};
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('视视：先决定分成几份，再涂一涂。'),
        Slider(
          key: const Key('fraction-parts'),
          value: _parts.toDouble(),
          min: 2,
          max: 8,
          divisions: 6,
          onChanged: (v) => setState(() {
            _parts = v.round();
            _filled.removeWhere((i) => i >= _parts);
          }),
        ),
        Row(
          children: [
            for (var i = 0; i < _parts; i++)
              Expanded(
                child: GestureDetector(
                  key: Key('fraction-cell-$i'),
                  onTap: () => setState(
                    () => _filled.contains(i)
                        ? _filled.remove(i)
                        : _filled.add(i),
                  ),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: _filled.contains(i)
                          ? LxColors.sun
                          : LxColors.starOff,
                      border: Border.all(color: LxColors.outline, width: 1.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '平均分成 $_parts 份，涂了 ${_filled.length} 份',
          key: const Key('fraction-info'),
        ),
      ],
    );
  }
}

/// 回看册：只列出已掌握知识点的名称，不含题目与答案。
class ReviewBook extends StatelessWidget {
  const ReviewBook({super.key, required this.names});
  final List<String> names;
  @override
  Widget build(BuildContext context) {
    if (names.isEmpty) {
      return const LxEmptyState(message: '还没有已掌握的知识点，继续闯关吧！');
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final n in names)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: LxCard(
              padding: const EdgeInsets.all(12),
              child: Text(
                n,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
