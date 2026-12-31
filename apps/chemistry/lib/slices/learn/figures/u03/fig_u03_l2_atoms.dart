// u03.l2 第 3、4、5 屏：原子的质子数、电子数与结构示意图、离子的形成
// （课本 P72–P74，书页 65–67：氢、碳、氧、钠、氯等原子的构成；原子结构示意图；
// 钠原子失去一个电子、氯原子得到一个电子成为离子）。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../content/atom_palette.dart';
import '../atom_draw.dart';
import '../figure_kit.dart';

/// 原子的质子数与各电子层电子数（课本 P72–P73 的示例原子）。
const Map<String, ({int protons, List<int> shells})> kAtomShells = {
  'H': (protons: 1, shells: [1]),
  'C': (protons: 6, shells: [2, 4]),
  'O': (protons: 8, shells: [2, 6]),
  'Na': (protons: 11, shells: [2, 8, 1]),
  'Cl': (protons: 17, shells: [2, 8, 7]),
};

const Map<String, String> _names = {
  'H': '氢',
  'C': '碳',
  'O': '氧',
  'Na': '钠',
  'Cl': '氯',
};

/// 在 [c] 处画原子结构示意图：圆圈里写质子数（带正号），每层一个圆弧，弧上点电子。
void drawShellDiagram(
  Canvas canvas,
  Offset c,
  double radius,
  int protons,
  List<int> shells, {
  int? rings,
}) {
  // 电子层半径按「原子」的层数定：离子失去最外层后，里面各层的大小位置不变
  final nShell = rings ?? shells.length;
  final core = radius * .26;
  final shellLine = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..color = const Color(0xFF9FB4D1);
  canvas.drawCircle(
    c,
    core,
    Paint()..color = kProtonColor.withValues(alpha: .9),
  );
  drawLabel(
    canvas,
    '+$protons',
    c,
    core * .9,
    color: const Color(0xFFFFFFFF),
    weight: FontWeight.w700,
  );
  for (var s = 0; s < shells.length; s++) {
    final rs = core + (radius - core) * (s + 1) / nShell;
    canvas.drawCircle(c, rs, shellLine);
    final n = shells[s];
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (i + .5) * 2 * math.pi / n + s * .35;
      canvas.drawCircle(
        c + Offset(math.cos(a) * rs, math.sin(a) * rs),
        radius * .055 + 1.5,
        Paint()..color = kElectronColor,
      );
    }
  }
}

enum AtomFigureMode { balance, diagram, ion }

class AtomFigure extends StatefulWidget {
  const AtomFigure(this.mode, {super.key});
  final AtomFigureMode mode;

  @override
  State<AtomFigure> createState() => AtomFigureState();
}

class AtomFigureState extends State<AtomFigure> {
  String sym = 'C';
  bool changed = false; // 离子屏：已经失去/得到电子

  static const _ionSyms = ['Na', 'Cl'];

  List<String> get syms => widget.mode == AtomFigureMode.ion
      ? _ionSyms
      : const ['H', 'C', 'O', 'Na', 'Cl'];

  @override
  void initState() {
    super.initState();
    if (widget.mode == AtomFigureMode.ion) sym = 'Na';
  }

  @override
  Widget build(BuildContext context) {
    final info = kAtomShells[sym]!;
    final e = info.shells.fold<int>(0, (a, b) => a + b);
    final shells = [...info.shells];
    var electrons = e;
    var charge = 0;
    if (widget.mode == AtomFigureMode.ion && changed) {
      if (sym == 'Na') {
        shells.removeLast(); // 失去最外层 1 个电子
        electrons -= 1;
        charge = 1;
      } else {
        shells[shells.length - 1] += 1; // 氯得到 1 个电子，最外层 8 个
        electrons += 1;
        charge = -1;
      }
    }
    final caption = switch (widget.mode) {
      AtomFigureMode.balance =>
        '${_names[sym]}原子：质子 ${info.protons} 个（正电），电子 $e 个（负电），正负相等，所以整个原子不显电性',
      AtomFigureMode.diagram =>
        '${_names[sym]}原子结构示意图：圆圈里是质子数，弧线是电子层，弧上的点是电子（各层 ${info.shells.join('、')} 个）',
      AtomFigureMode.ion =>
        changed
            ? (sym == 'Na'
                  ? '钠离子：质子 11 个，电子 10 个，带 1 个单位正电荷（Na⁺）。离子的结构示意图是拓展，课本只讲电子的得失'
                  : '氯离子：质子 17 个，电子 18 个，带 1 个单位负电荷（Cl⁻）。离子的结构示意图是拓展，课本只讲电子的得失')
            : '${_names[sym]}原子：质子 ${info.protons} 个，电子 $e 个，不显电性',
    };
    return Column(
      key: Key('fig-atom-${widget.mode.name}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: caption,
          child: CustomPaint(
            painter: _AtomPainter(
              widget.mode,
              info.protons,
              shells,
              electrons,
              charge,
              sym,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final s in syms)
              ChoiceChip(
                label: Text('${_names[s]} $s'),
                selected: sym == s,
                onSelected: (_) => setState(() {
                  sym = s;
                  changed = false;
                }),
              ),
            if (widget.mode == AtomFigureMode.ion)
              FilledButton(
                key: const Key('fig-ion-toggle'),
                onPressed: () => setState(() => changed = !changed),
                child: Text(
                  changed ? '变回原子' : (sym == 'Na' ? '失去 1 个电子' : '得到 1 个电子'),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AtomPainter extends CustomPainter {
  _AtomPainter(
    this.mode,
    this.protons,
    this.shells,
    this.electrons,
    this.charge,
    this.sym,
  );
  final AtomFigureMode mode;
  final int protons;
  final List<int> shells;
  final int electrons;
  final int charge;
  final String sym;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final radius = math.min(0.44 * h, 0.2 * w);
    final c = Offset(0.5 * w, 0.5 * h);
    drawShellDiagram(
      canvas,
      c,
      radius,
      protons,
      shells,
      rings: kAtomShells[sym]!.shells.length,
    );
    if (mode == AtomFigureMode.balance) {
      // 左边质子（正电），右边电子（负电），下方说明两者相加为 0
      final fs = h * .08 + 3;
      drawLabel(
        canvas,
        '质子 +$protons',
        Offset(0.14 * w, 0.45 * h),
        fs,
        color: kProtonColor,
        weight: FontWeight.w700,
      );
      drawLabel(
        canvas,
        '电子 −$electrons',
        Offset(0.86 * w, 0.45 * h),
        fs,
        color: kElectronColor,
        weight: FontWeight.w700,
      );
      drawLabel(
        canvas,
        '(+$protons) + (−$electrons) = 0，所以不显电性',
        Offset(0.5 * w, 0.95 * h),
        h * .06 + 2,
      );
    }
    if (mode == AtomFigureMode.ion) {
      drawLabel(
        canvas,
        charge == 0 ? sym : '$sym${charge > 0 ? '⁺' : '⁻'}',
        Offset(0.86 * w, 0.2 * h),
        h * .1 + 3,
        weight: FontWeight.w700,
        color: atomColorOf(sym) == const Color(0xFFF3F6FA)
            ? const Color(0xFF3D4A5C)
            : atomColorOf(sym),
      );
      drawLabel(
        canvas,
        '质子 $protons  电子 $electrons',
        Offset(0.5 * w, 0.95 * h),
        h * .06 + 2,
      );
    }
  }

  @override
  bool shouldRepaint(_AtomPainter old) => true;
}
