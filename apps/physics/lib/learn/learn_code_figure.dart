// 学习屏「代码画的配图」：figure 写成 `code:<名字>` 时，不读 svg，而是画一个可拖动的图。
// 用于要求刻度、读数精确的图（尺子等），不能用插画代替（见 docs/planning/physics-visual-audit.md）。
import 'package:material_ui/material_ui.dart';

import 'figures/ch01_figures.dart';
import 'figures/ch02_figures.dart';
import 'figures/ch03_figures.dart';
import 'figures/ch04_figures.dart';
import 'figures/ch05_figures.dart';
import 'figures/ch06_figures.dart';
import 'learn_sim_ch01.dart';

/// 物理主题蓝：所有代码配图里的滑块、选中的小按钮统一用它。
const Color kPhysicsBlue = Color(0xFF1A66C8);

const String kCodeFigurePrefix = 'code:';

bool isCodeFigure(String? figure) =>
    figure != null && figure.startsWith(kCodeFigurePrefix);

/// 名字未登记时返回空盒子，不抛错。各章的图登记在 figures/chNN_figures.dart。
final Map<String, Widget Function()> _all = {
  'ch01_ruler_read': () => const LearnRulerReadSim(),
  ...ch01CodeFigures,
  ...ch02CodeFigures,
  ...ch03CodeFigures,
  ...ch04CodeFigures,
  ...ch05CodeFigures,
  ...ch06CodeFigures,
};

Widget learnCodeFigure(String figure) {
  final f = _all[figure.substring(kCodeFigurePrefix.length)];
  return f == null ? const SizedBox.shrink() : _BlueTheme(child: f());
}

class _BlueTheme extends StatelessWidget {
  const _BlueTheme({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Theme(
      data: t.copyWith(
        sliderTheme: t.sliderTheme.copyWith(
          activeTrackColor: kPhysicsBlue,
          thumbColor: kPhysicsBlue,
          overlayColor: kPhysicsBlue.withValues(alpha: 0.12),
          valueIndicatorColor: kPhysicsBlue,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: kPhysicsBlue),
        ),
        chipTheme: t.chipTheme.copyWith(
          selectedColor: kPhysicsBlue.withValues(alpha: 0.18),
          checkmarkColor: kPhysicsBlue,
        ),
      ),
      child: child,
    );
  }
}
