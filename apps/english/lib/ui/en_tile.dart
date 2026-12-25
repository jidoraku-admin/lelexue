import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 英语游戏牌面/碎片/按钮文字的统一样式（EN-T-402）：
/// 显式带共通字体族与写死的深色，不依赖宿主主题（网页版曾因此牌面无字）。
TextStyle enTileStyle({
  double fontSize = 18,
  FontWeight? fontWeight,
  Color color = const Color(0xFF1A1A1A),
  double? letterSpacing,
  TextDecoration? decoration,
}) => TextStyle(
  fontFamily: LxTheme.fontFamily,
  fontSize: fontSize,
  fontWeight: fontWeight,
  color: color,
  letterSpacing: letterSpacing,
  decoration: decoration,
);

/// 包住共通 DragBuildView：它的牌面/按钮文字走继承样式，这里补上共通字体族与深色（EN-T-402）。
class EnDragScope extends StatelessWidget {
  const EnDragScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TextStyle(
      fontFamily: LxTheme.fontFamily,
      color: const Color(0xFF1A1A1A),
    ),
    child: child,
  );
}

/// 自绘牌：Material + InkWell，底色/边框/字色写死，文字按格宽缩放不截断。
class EnTile extends StatelessWidget {
  const EnTile({
    super.key,
    required this.label,
    required this.onTap,
    this.fontSize = 22,
    this.minSize = const Size(48, 48),
  });

  final String label;
  final VoidCallback? onTap;
  final double fontSize;
  final Size minSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: enabled ? Colors.blue : const Color(0xFFBDBDBD)),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSize.width,
        minHeight: minSize.height,
      ),
      child: Material(
        color: enabled ? Colors.white : const Color(0xFFEEEEEE),
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          enableFeedback: false,
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: enTileStyle(
                    fontSize: fontSize,
                    color: enabled
                        ? const Color(0xFF1A1A1A)
                        : const Color(0xFF9E9E9E),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
