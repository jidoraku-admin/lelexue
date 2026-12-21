import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

/// 视觉 v2 提示条（PH-IN-28）：圆角、v2 文字色底，不用默认灰黑方条。
/// 照 apps/math 的 mathToast 先例在本科内自写，不等共通。
SnackBar physicsToast(String text, {Key? key}) => SnackBar(
  key: key,
  content: Text(
    text,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
  ),
  backgroundColor: LxColors.text,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(LxTheme.cardRadius / 2),
  ),
);
