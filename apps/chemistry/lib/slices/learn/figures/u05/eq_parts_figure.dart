// 化学方程式的组成（课本 P124–P126，书页 117–119）：点按钮高亮方程式里的反应物、生成物、
// 等号、条件、状态符号。只用 Flutter 文字，不画图，字用随包字体。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../draw_kit_u4_7.dart';
import '../figure_kit.dart';

class EqPartsFigure extends StatefulWidget {
  const EqPartsFigure({super.key});

  @override
  State<EqPartsFigure> createState() => _EqPartsFigureState();
}

/// 方程式切成的片段：0 反应物 1 等号 2 生成物 3 条件 4 气体符号。
class _Part {
  const _Part(this.label, this.parts, this.note);
  final String label;
  final Set<int> parts;
  final String note;
}

const List<_Part> _parts = [
  _Part('反应物', {0}, '左边写反应物：过氧化氢（H₂O₂）。'),
  _Part('生成物', {2, 4}, '右边写生成物：水（H₂O）和氧气（O₂）。'),
  _Part('等号', {1}, '中间用等号连接，表示左右两边的原子个数相等。'),
  _Part('条件', {3}, '反应条件写在等号上面：这里是二氧化锰作催化剂。'),
  _Part('状态符号', {4}, '生成物里的气体，在化学式右边标「↑」。'),
];

class _EqPartsFigureState extends State<EqPartsFigure> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final on = _parts[_sel].parts;
    TextStyle st(int p) => TextStyle(
      fontFamily: LxTheme.fontFamily,
      fontSize: 26,
      fontWeight: FontWeight.bold,
      color: on.contains(p) ? kAccent : kInk,
      backgroundColor: on.contains(p) ? const Color(0x33FFB02E) : null,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 2.6,
          caption: '2H₂O₂ 的前面是化学计量数（配平的系数）',
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('2H₂O₂', style: st(0), key: const Key('eqp-0')),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('二氧化锰', style: st(3).copyWith(fontSize: 13), key: const Key('eqp-3')),
                    Text(' ＝ ', style: st(1), key: const Key('eqp-1')),
                  ],
                ),
                Text('2H₂O + O₂', style: st(2), key: const Key('eqp-2')),
                Text('↑', style: st(4), key: const Key('eqp-4')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FigureChips(
          keyPrefix: 'eqp-chip',
          labels: [for (final p in _parts) p.label],
          selected: _sel,
          onSelected: (i) => setState(() => _sel = i),
        ),
        FigureNote(_parts[_sel].note),
      ],
    );
  }
}
