// C-IN-74：搭建类两页（装配、试运行）的确认按钮显式配色。
// 共通 DragBuildView 的 FilledButton 只靠主题推导字色，宿主主题不同时可能与底色相同；
// 这里在化学端显式指定底色与字色（白字 / 深橙底，对比度 ≥ 4.5），不改共通包
// （做法同数学 MA-98、物理 PH-IN-73）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 按钮底色与字色（对比度见 [buildButtonContrast]）。
const Color kBuildButtonBg = LxColors.brandEdge;
const Color kBuildButtonFg = Colors.white;

/// 字色与底色的 WCAG 对比度。
double buildButtonContrast(Color fg, Color bg) {
  final a = fg.computeLuminance() + 0.05;
  final b = bg.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

class BuildButtonTheme extends StatelessWidget {
  const BuildButtonTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    // 手机窄屏：零件与槽的字缩到 13，一行能放下两个零件，装配板和零件池
    // 才能同屏，手指拖得到（C-IN-319 发现 B2-2 在 360×640 放不进同一屏）。
    final narrow = MediaQuery.sizeOf(context).width < 480;
    return Theme(
      data: base.copyWith(
        textTheme: narrow
            ? base.textTheme.copyWith(
                bodyMedium: (base.textTheme.bodyMedium ?? const TextStyle())
                    .copyWith(fontSize: 13),
              )
            : base.textTheme,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kBuildButtonBg,
            foregroundColor: kBuildButtonFg,
            disabledBackgroundColor: const Color(0xFFD9DCE5),
            disabledForegroundColor: LxColors.text,
            minimumSize: const Size(48, 48),
            textStyle: const TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: kBuildButtonFg,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: LxColors.text,
            disabledForegroundColor: const Color(0xFF6B7280),
            // 「撤回／清空」与「试运行」同一套胶囊形态（描边），按钮一排看着一致。
            side: const BorderSide(color: LxColors.brandEdge, width: 1.5),
            shape: const StadiumBorder(),
            minimumSize: const Size(72, 48),
            textStyle: const TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}
