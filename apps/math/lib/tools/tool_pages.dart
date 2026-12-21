// 工具界面（MA-40-a，#3；依据 docs/product/math-tools-unlock-design.md 第二节）。
// 6 件工具只做辅助：不显示答案、不判断对错、不影响掌握度与经验、不处理个人信息。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:shared/widgets/widgets.dart'
    show LxCard, LxColors, LxEmptyState, LxTheme;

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
      appBar: mathAppBar(tool.name),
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
        Text('${(_mm / 10).toStringAsFixed(1)} 厘米'),
        Text('${(_mm / 100).toStringAsFixed(2)} 分米'),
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
class PlaceValueGrid extends StatelessWidget {
  const PlaceValueGrid({super.key});
  @override
  Widget build(BuildContext context) {
    const heads = ['千位', '百位', '十位', '个位'];
    return Column(
      children: [
        const Text('视视：把数字按数位填进格子里。'),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var i = 0; i < heads.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: TextField(
                    key: Key('grid-cell-$i'),
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    textAlign: TextAlign.center,
                    decoration: _mathCellDecoration(heads[i]),
                  ),
                ),
              ),
          ],
        ),
      ],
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
