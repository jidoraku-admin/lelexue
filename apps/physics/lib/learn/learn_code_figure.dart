// 学习屏「代码画的配图」：figure 写成 `code:<名字>` 时，不读 svg，而是画一个可拖动的图。
// 用于要求刻度、读数精确的图（尺子等），不能用插画代替（见 docs/planning/physics-visual-audit.md）。
import 'package:material_ui/material_ui.dart';

import 'learn_sim_ch01.dart';

const String kCodeFigurePrefix = 'code:';

bool isCodeFigure(String? figure) =>
    figure != null && figure.startsWith(kCodeFigurePrefix);

/// 名字未登记时返回空盒子，不抛错。
Widget learnCodeFigure(String figure) {
  switch (figure.substring(kCodeFigurePrefix.length)) {
    case 'ch01_ruler_read':
      return const LearnRulerReadSim();
    default:
      return const SizedBox.shrink();
  }
}
