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

/// 一个示例方程式：各片段的文字和每个按钮的说明（课本 P119 用高锰酸钾加热分解说明标「↑」）。
class _Example {
  const _Example(
    this.name,
    this.left,
    this.cond,
    this.right,
    this.gas,
    this.caption,
    this.parts,
  );
  final String name;
  final String left;
  final String cond;
  final String right;
  final String gas;
  final String caption;
  final List<_Part> parts;
}

const List<_Example> _examples = [
  _Example(
    '过氧化氢',
    '2H₂O₂',
    '二氧化锰',
    '2H₂O + O₂',
    '↑',
    '2H₂O₂ 的前面是化学计量数（配平的系数）',
    [
      _Part('反应物', {0}, '左边写反应物：过氧化氢（H₂O₂）。'),
      _Part('生成物', {2, 4}, '右边写生成物：水（H₂O）和氧气（O₂）。'),
      _Part('等号', {1}, '中间用等号连接，表示左右两边的原子个数相等。'),
      _Part('条件', {3}, '反应条件写在等号上面：这里是二氧化锰作催化剂。'),
      _Part('状态符号', {4}, '生成物里的气体，在化学式右边标「↑」。'),
    ],
  ),
  _Example(
    '高锰酸钾',
    '2KMnO₄',
    '加热',
    'K₂MnO₄ + MnO₂ + O₂',
    '↑',
    '加热高锰酸钾制氧气：反应条件「加热」写在等号上面',
    [
      _Part('反应物', {0}, '左边写反应物：高锰酸钾（KMnO₄），是固体。'),
      _Part('生成物', {2, 4}, '右边写生成物：锰酸钾（K₂MnO₄）、二氧化锰（MnO₂）和氧气（O₂）。'),
      _Part('等号', {1}, '中间用等号连接，表示左右两边的原子个数相等。'),
      _Part('条件', {3}, '反应条件写在等号上面：这里是加热。'),
      _Part('状态符号', {4}, '反应物里没有气体、生成物里有气体，才在气体的化学式右边标「↑」：这里只有 O₂ 标。'),
    ],
  ),
];

class _EqPartsFigureState extends State<EqPartsFigure> {
  int _sel = 0;
  int _ex = 0;

  @override
  Widget build(BuildContext context) {
    final ex = _examples[_ex];
    final parts = ex.parts;
    final on = parts[_sel].parts;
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
          caption: ex.caption,
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(ex.left, style: st(0), key: const Key('eqp-0')),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ex.cond,
                      style: st(3).copyWith(fontSize: 13),
                      key: const Key('eqp-3'),
                    ),
                    Text(' ＝ ', style: st(1), key: const Key('eqp-1')),
                  ],
                ),
                Text(ex.right, style: st(2), key: const Key('eqp-2')),
                Text(ex.gas, style: st(4), key: const Key('eqp-4')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FigureChips(
          keyPrefix: 'eqp-ex',
          labels: [for (final e in _examples) e.name],
          selected: _ex,
          onSelected: (i) => setState(() => _ex = i),
        ),
        FigureChips(
          keyPrefix: 'eqp-chip',
          labels: [for (final p in parts) p.label],
          selected: _sel,
          onSelected: (i) => setState(() => _sel = i),
        ),
        FigureNote(parts[_sel].note),
      ],
    );
  }
}
