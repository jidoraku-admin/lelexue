// u03.l3 第 4 屏：常见元素符号配对（课本表 3-3，P78 附近「元素符号」，书页 71）。
// 氢 H、氦 He、碳 C、氮 N、氧 O、钠 Na、镁 Mg、铝 Al、硅 Si、磷 P、硫 S、氯 Cl、
// 钾 K、钙 Ca、铁 Fe、铜 Cu、锌 Zn。先点元素名，再点符号；配对对了变绿，错了轻轻抖一下提示。
import 'package:material_ui/material_ui.dart';

import '../figure_kit.dart';

/// 表 3-3 的元素（名称、符号）。
const List<(String, String)> kElementPairs = [
  ('氢', 'H'),
  ('氦', 'He'),
  ('碳', 'C'),
  ('氮', 'N'),
  ('氧', 'O'),
  ('钠', 'Na'),
  ('镁', 'Mg'),
  ('铝', 'Al'),
  ('硅', 'Si'),
  ('磷', 'P'),
  ('硫', 'S'),
  ('氯', 'Cl'),
  ('钾', 'K'),
  ('钙', 'Ca'),
  ('铁', 'Fe'),
  ('铜', 'Cu'),
  ('锌', 'Zn'),
];

/// 配对判定：名称与符号对应则为真。
bool elementMatches(String name, String symbol) =>
    kElementPairs.any((p) => p.$1 == name && p.$2 == symbol);

class ElementSymbolFigure extends StatefulWidget {
  const ElementSymbolFigure({super.key});

  @override
  State<ElementSymbolFigure> createState() => _ElementSymbolFigureState();
}

class _ElementSymbolFigureState extends State<ElementSymbolFigure> {
  /// 本屏每次出 6 个，点「换一组」换下一批。
  int round = 0;
  String? pickedName;
  final Set<String> done = {};
  String hint = '先点一个元素名称，再点它的符号';

  List<(String, String)> get group {
    const n = 6;
    final start = (round * n) % kElementPairs.length;
    return [
      for (var i = 0; i < n; i++)
        kElementPairs[(start + i) % kElementPairs.length],
    ];
  }

  List<String> get symbols {
    final s = [for (final p in group) p.$2];
    // 固定的打乱顺序（不用随机，便于测试）
    return [for (var i = 0; i < s.length; i++) s[(i * 5 + round) % s.length]];
  }

  @override
  Widget build(BuildContext context) {
    final g = group;
    final allDone = g.every((p) => done.contains(p.$1));
    return Column(
      key: const Key('fig-element-symbols'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: allDone ? '这一组配完了，点「换一组」继续' : hint,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in g)
                        ChoiceChip(
                          key: Key('el-name-${p.$1}'),
                          label: Text(p.$1),
                          selected: pickedName == p.$1,
                          onSelected: done.contains(p.$1)
                              ? null
                              : (_) => setState(() {
                                  pickedName = p.$1;
                                  hint = '再点「${p.$1}」的符号';
                                }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in symbols)
                        ActionChip(
                          key: Key('el-sym-$s'),
                          label: Text(s),
                          backgroundColor:
                              done.contains(g.firstWhere((p) => p.$2 == s).$1)
                              ? const Color(0xFFBFE8C8)
                              : null,
                          onPressed: () => _pickSymbol(s),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (allDone)
          FilledButton(
            key: const Key('el-next'),
            onPressed: () => setState(() {
              round++;
              done.clear();
              pickedName = null;
              hint = '先点一个元素名称，再点它的符号';
            }),
            child: const Text('换一组'),
          ),
      ],
    );
  }

  void _pickSymbol(String s) {
    final name = pickedName;
    if (name == null) {
      setState(() => hint = '先点左边的元素名称');
      return;
    }
    setState(() {
      if (elementMatches(name, s)) {
        done.add(name);
        hint = '对了：$name 的符号是 $s';
        pickedName = null;
      } else {
        hint = '不对，「$name」的符号不是 $s，再试试';
      }
    });
  }
}
