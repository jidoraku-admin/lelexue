// 「学」页每屏配图的登记处：键是「课 id#屏号（从 1 数）」，如 'u03.l1#3'。
// 屏上有登记的图就显示它，否则按原有逻辑（动画、情景/示意图屏）。
// 约定：第一到三单元的图写在 figures_u1_3.dart，第四到七单元的图写在 figures_u4_7.dart，
// 各自只改自己的文件；本文件只合并两张表，除非新增文件，不要改。
import 'package:material_ui/material_ui.dart';

import 'figure_kit.dart';
import 'figures_u1_3.dart';
import 'figures_u4_7.dart';

final Map<String, ScreenFigureBuilder> kScreenFigures = {
  ...kFiguresU1to3,
  ...kFiguresU4to7,
};

/// [lessonShortId] 如 'u03.l1'，[screenNo] 从 1 数。
Widget? screenFigureOf(
  BuildContext context,
  String lessonShortId,
  int screenNo,
) {
  final b = kScreenFigures['$lessonShortId#$screenNo'];
  if (b == null) return null;
  // 统一套上配图主题（滑块、选择标签、按钮的颜色），各图不用自己处理
  return FigureTheme(child: b(context));
}
