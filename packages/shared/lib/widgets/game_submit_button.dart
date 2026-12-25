import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 游戏「检查 / 确认」按钮（S-73-c ③）。
/// 底色、字色、字号全部显式指定，不依赖宿主主题推导：
/// 宿主 colorScheme 的 primary 与 onPrimary 相近时，FilledButton 会变成空胶囊。
class GameSubmitButton extends StatelessWidget {
  const GameSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  static const Color background = LxColors.brandEdge;
  static const Color foreground = Colors.white;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: const Color(0xFFD9DCE5),
          disabledForegroundColor: LxColors.text,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: LxTheme.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Text(label),
      );
}
