import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

/// 视觉 v2 顶栏：v2 底色、无阴影与滚动着色、标题加粗用 v2 文字色。
AppBar lxAppBar({String? title, Widget? leading}) => AppBar(
  title: title == null
      ? null
      : Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
  leading: leading,
  backgroundColor: LxColors.background,
  surfaceTintColor: LxColors.background,
  elevation: 0,
  scrolledUnderElevation: 0,
);
