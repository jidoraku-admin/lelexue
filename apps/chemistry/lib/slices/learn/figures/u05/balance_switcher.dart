// 在几个质量守恒实验之间切换的外壳（讲解屏同时提到两个实验时用）。
import 'package:material_ui/material_ui.dart';

import '../draw_kit_u4_7.dart';
import 'balance_figure.dart';
import 'balance_model.dart';

class BalanceSwitcher extends StatefulWidget {
  const BalanceSwitcher({
    super.key,
    required this.cases,
    required this.labels,
    this.initialAfter = false,
  });

  final List<BalanceCase> cases;
  final List<String> labels;
  final bool initialAfter;

  @override
  State<BalanceSwitcher> createState() => _BalanceSwitcherState();
}

class _BalanceSwitcherState extends State<BalanceSwitcher> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BalanceFigure(
          key: ValueKey('bal-${widget.cases[_i].id}'),
          kase: widget.cases[_i],
          initialAfter: widget.initialAfter,
        ),
        const SizedBox(height: 8),
        FigureChips(
          keyPrefix: 'bal-case',
          labels: widget.labels,
          selected: _i,
          onSelected: (i) => setState(() => _i = i),
        ),
      ],
    );
  }
}
