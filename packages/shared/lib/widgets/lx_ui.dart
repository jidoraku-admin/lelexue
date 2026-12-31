import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../feedback/feedback_sound.dart';
import '../feedback/feedback_tones.dart';
import '../progress/lesson_lamps.dart' show lessonUnlockAllBuild;
import 'lesson_phase_tabs.dart';
import 'lx_frame.dart';
import 'mascot.dart' show brandAssetPath;

/// 视觉 v2 令牌与组件（S-58-b，依据 docs/architecture/shared/ui-visual-v2.md §3、§6，S-43-73 已定稿）。
/// 只负责外观；不计算经验、星级、解锁，不调用接口。无循环动画、无闪烁（0043）。
class LxColors {
  const LxColors._();

  static const Color background = Color(0xFFF4F7FF);
  static const Color text = Color(0xFF1F2A44);
  static const Color textSecondary = Color(0xFF5B6785);
  static const Color brandStart = Color(0xFFE8650F);
  static const Color brandEnd = Color(0xFFEC6A16);
  static const Color brandEdge = Color(0xFFB94E08);
  static const Color brandAccent = Color(0xFFFF8A3D);
  static const Color sun = Color(0xFFFFC83D);
  static const Color starOff = Color(0xFFD9DEEA);
  static const Color outline = Color(0xFFC9D2E6);
  static const Color tileEdge = Color(0xFFDCE2F0);
  static const Color correct = Color(0xFF23A055);
  static const Color correctBg = Color(0xFFE6F6EC);
  static const Color explainBg = Color(0xFFFFF6E0);
  static const Color error = Color(0xFFB3261E);

  /// 学科渐变（左上→右下，白字）。
  static const Map<String, List<Color>> subjectGradients = {
    'english': [Color(0xFF5B4BD6), Color(0xFF3A68D8)],
    'math': [Color(0xFF087464), Color(0xFF0A7083)],
    'chinese': [Color(0xFFB83C24), Color(0xFFC0343F)],
    'physics': [Color(0xFF1A66C8), Color(0xFF2556C0)],
    'chemistry': [Color(0xFF157A3C), Color(0xFF0F7650)],
  };

  static const List<Color> _fallbackGradient = [brandStart, brandEnd];

  static List<Color> gradientOf(String subject) =>
      subjectGradients[subject] ?? _fallbackGradient;

  /// 学科主色（渐变起点）。
  static Color subjectColor(String subject) => gradientOf(subject).first;

  /// 学科浅底：学科色 10% 透明度。
  static Color subjectTint(String subject) =>
      subjectColor(subject).withValues(alpha: 0.10);

  /// 学科色文字：在白底与学科浅底（10%）上都不低于 4.5:1（S-66-c）。
  /// 主色已达标则原样返回；否则整体压暗，五科共用，不得各科自调色值。
  static Color subjectTextColor(String subject) {
    final base = subjectColor(subject);
    final tint = Color.alphaBlend(subjectTint(subject), background);
    var c = base;
    for (var i = 0; i < 20; i++) {
      if (_contrast(c, Colors.white) >= 4.5 && _contrast(c, tint) >= 4.5) {
        return c;
      }
      c = Color.lerp(c, Colors.black, 0.05)!;
    }
    return c;
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  static LinearGradient subjectGradient(String subject) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradientOf(subject),
  );

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandStart, brandEnd],
  );

  /// 卡片两层柔阴影。
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x1A283C78), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x14283C78), blurRadius: 3, offset: Offset(0, 1)),
  ];
}

/// 视觉 v2 主题（旧 `UiTokens.theme()` 直接返回本主题）。
class LxTheme {
  /// 宽屏（桌面）起点：≥1000 启用 1200 版心、主按钮限宽（版面标准 ②④）。
  static const double desktopBreakpoint = 1000;

  /// 宽屏主按钮最大宽。
  static const double wideButtonMaxWidth = 360;

  /// 宽屏版心最大宽（1000–1599）。
  static const double desktopMaxContentWidth = 1200;

  /// 超宽屏（≥1600）起点、版心最大宽与字号倍率：卡片与字号一起放大，不只拉长。
  static const double ultraBreakpoint = 1600;
  static const double ultraMaxContentWidth = 1580;
  static const double ultraTextScale = 1.15;

  /// 当前窗口宽度对应的版心最大宽：<1000 为 [narrow]，1000–1599 为 1200，≥1600 为 1580。
  static double contentWidthFor(double width, {double narrow = 960}) =>
      width >= ultraBreakpoint
          ? ultraMaxContentWidth
          : (width >= desktopBreakpoint ? desktopMaxContentWidth : narrow);

  /// ≥1600 时对子树文字再放大 [ultraTextScale]（只作用于该子树，不动全局 Theme）。
  static Widget ultraScaled(BuildContext context, Widget child) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < ultraBreakpoint) return child;
    return MediaQuery(
      data: mq.copyWith(
        textScaler: TextScaler.linear(mq.textScaler.scale(1) * ultraTextScale),
      ),
      child: child,
    );
  }

  const LxTheme._();

  static const double cardRadius = 20;
  static const double largeCardRadius = 24;
  static const double buttonRadius = 28;
  static const double buttonHeight = 56;
  static const double edgeDepth = 4;
  static const double pressedDepth = 2;
  static const double iconButtonSize = 44;
  static const Duration pressDuration = Duration(milliseconds: 100);

  /// 共通中文字体（S-56-a）：随 shared 包打包，网页版不再依赖 Google CDN 回退字体。
  static const String fontFamily = 'packages/shared/NotoSansSC';

  static ThemeData theme() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: LxColors.brandStart,
          brightness: Brightness.light,
        ).copyWith(
          primary: LxColors.brandEdge,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: LxColors.text,
          error: LxColors.error,
        );
    return ThemeData(
      fontFamily: fontFamily,
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: LxColors.background,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 18, color: LxColors.text),
        bodyMedium: TextStyle(fontSize: 16, color: LxColors.text),
        bodySmall: TextStyle(fontSize: 14, color: LxColors.textSecondary),
        labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: LxColors.text,
        ),
        headlineSmall: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: LxColors.text,
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shadowColor: const Color(0x1A283C78),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LxColors.background,
        foregroundColor: LxColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // S-73-c ③：底色与字色显式指定，各科裸 FilledButton 不再靠推导，杜绝空胶囊。
          backgroundColor: LxColors.brandEdge,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFD9DCE5),
          disabledForegroundColor: LxColors.text,
          minimumSize: const Size(48, buttonHeight),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: LxColors.text,
          side: const BorderSide(color: LxColors.outline, width: 2),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFEEF1F8),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// 带点按缩放（0.97，≤100ms）的可点容器；跟随「减少动效」。
class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, this.onTap, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down && !reduce ? 0.97 : 1,
          duration: reduce ? Duration.zero : LxTheme.pressDuration,
          child: widget.child,
        ),
      ),
    );
  }
}

/// 白卡：无描边、圆角 20（大卡 24）、两层柔阴影，可选点按缩放。
class LxCard extends StatelessWidget {
  const LxCard({
    super.key,
    required this.child,
    this.onTap,
    this.large = false,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
    this.gradient,
    this.outlineColor,
    this.outlineWidth = 3,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool large;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Gradient? gradient;

  /// 学科浅色外框（当前单元卡）；缺省无外框。
  final Color? outlineColor;
  final double outlineWidth;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      large ? LxTheme.largeCardRadius : LxTheme.cardRadius,
    );
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: radius,
        boxShadow: LxColors.cardShadow,
        border: outlineColor == null
            ? null
            : Border.all(color: outlineColor!, width: outlineWidth),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Padding(padding: padding, child: child),
      ),
    );
    return onTap == null ? box : _Pressable(onTap: onTap, child: box);
  }
}

enum _LxButtonKind { primary, secondary, subject }

/// 立体按钮：主按钮橙色渐变 + 底边 4 像素，按下下沉 2 像素（≤100ms）。
class LxButton extends StatefulWidget {
  const LxButton._({
    super.key,
    required this.label,
    required this.onPressed,
    required this.kind,
    this.subject,
    this.expand = true,
    this.shrinkLabel = false,
  });

  const LxButton.primary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    bool expand = true,
    bool shrinkLabel = false,
  }) : this._(
         key: key,
         label: label,
         onPressed: onPressed,
         kind: _LxButtonKind.primary,
         expand: expand,
         shrinkLabel: shrinkLabel,
       );

  const LxButton.secondary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    bool expand = true,
  }) : this._(
         key: key,
         label: label,
         onPressed: onPressed,
         kind: _LxButtonKind.secondary,
         expand: expand,
       );

  const LxButton.subject(
    String code, {
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    bool expand = true,
  }) : this._(
         key: key,
         label: label,
         onPressed: onPressed,
         kind: _LxButtonKind.subject,
         subject: code,
         expand: expand,
       );

  final String label;
  final VoidCallback? onPressed;
  final _LxButtonKind kind;
  final String? subject;
  final bool expand;

  /// 文字太长放不下时整体缩小（不省略、不丢字），用于「继续学 数学 · 第2单元 混合运算」这类带名字的按钮。
  final bool shrinkLabel;

  @override
  State<LxButton> createState() => _LxButtonState();
}

class _LxButtonState extends State<LxButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final secondary = widget.kind == _LxButtonKind.secondary;
    final gradient = switch (widget.kind) {
      _LxButtonKind.primary => LxColors.brandGradient,
      _LxButtonKind.subject => LxColors.subjectGradient(widget.subject!),
      _LxButtonKind.secondary => null,
    };
    final edge = switch (widget.kind) {
      _LxButtonKind.primary => LxColors.brandEdge,
      _LxButtonKind.subject => Color.alphaBlend(
        const Color(0x55000000),
        LxColors.gradientOf(widget.subject!).last,
      ),
      _LxButtonKind.secondary => LxColors.outline,
    };
    final depth = _down ? LxTheme.pressedDepth : LxTheme.edgeDepth;
    final label = Text(
      widget.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: secondary ? 18 : 20,
        fontWeight: FontWeight.w800,
        color: secondary ? LxColors.text : Colors.white,
      ),
    );
    final Widget shrunk = widget.shrinkLabel
        ? FittedBox(fit: BoxFit.scaleDown, child: label)
        : label;
    final face = Container(
      height: LxTheme.buttonHeight - LxTheme.edgeDepth,
      // 不撑满时按文字实际宽度收缩（不用 IntrinsicWidth：宽屏下字体回退
      // 还没算准宽度，会把「🔊 听单词」截成「🔊 听…」）。
      alignment: widget.expand ? Alignment.center : null,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: secondary ? Colors.white : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(LxTheme.buttonRadius),
        border: secondary
            ? Border.all(color: LxColors.outline, width: 2)
            : null,
      ),
      child: widget.expand ? shrunk : Center(widthFactor: 1, child: shrunk),
    );
    final body = AnimatedContainer(
      duration: reduce ? Duration.zero : LxTheme.pressDuration,
      margin: EdgeInsets.only(top: LxTheme.edgeDepth - depth),
      padding: EdgeInsets.only(bottom: depth),
      decoration: BoxDecoration(
        color: edge,
        borderRadius: BorderRadius.circular(LxTheme.buttonRadius),
      ),
      child: face,
    );
    final screenW = MediaQuery.maybeOf(context)?.size.width ?? 0;
    final capWide = widget.expand &&
        screenW >= LxTheme.desktopBreakpoint;
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          onTap: widget.onPressed,
          child: SizedBox(
            width: widget.expand ? double.infinity : null,
            height: LxTheme.buttonHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: widget.expand
                  ? body
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [Flexible(child: body)],
                    ),
            ),
          ),
        ),
      ),
    );
    // 宽屏（≥1000）主/次/科目按钮宽 ≤360 居中（主次同宽）；手机与平板仍全宽。
    if (!capWide) return button;
    return Align(
      heightFactor: 1,
      child: ConstrainedBox(
        key: const Key('lx-primary-capped'),
        constraints: const BoxConstraints(maxWidth: LxTheme.wideButtonMaxWidth),
        child: button,
      ),
    );
  }
}

/// 44×44 白底圆角 14 的图标钮（点击区外扩到 48）。
class LxIconButton extends StatelessWidget {
  const LxIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = LxColors.text,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: _Pressable(
      onTap: onPressed,
      semanticLabel: tooltip,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(
          child: Container(
            width: LxTheme.iconButtonSize,
            height: LxTheme.iconButtonSize,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: LxColors.cardShadow,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
        ),
      ),
    ),
  );
}

/// 进度显示用：已学 N / M（不出现「落后」「未完成」，§8）。
String lxProgressText(int done, int total) =>
    total <= 0 ? '还没开始' : '已完成 $done / $total 课';

/// 首页与成长页学科卡：渐变底、白字科名、当前单元、进度条、右下插画槽。
class SubjectGradientCard extends StatelessWidget {
  const SubjectGradientCard({
    super.key,
    required this.subject,
    required this.name,
    required this.onTap,
    this.subtitle,
    this.learned = 0,
    this.total = 0,
    this.illustration,
    this.illustrationSize = 64,
    this.unitName,
    this.unitThumb,
    this.tag,
    this.stars = 0,
    this.mastered = 0,
    this.background,
    this.startLabel,
  });

  final String subject;
  final String name;

  /// 版本册次（如「人教版 三年级上册」）；取不到传 null 即省略。
  final String? subtitle;

  /// 整卡底图（如 SceneAssets.banner(subject)）；上面压一层科目主题色渐变保证白字对比。
  final Widget? background;

  /// 没有学习记录时进度行显示的引导语（如「从这里开始」）；缺省仍为「还没开始」。
  final String? startLabel;

  /// 当前单元/任务名（可空）；有则在科名下显示一行，前面可带 [unitThumb] 小图。
  final String? unitName;
  final Widget? unitThumb;

  /// 小标签（如「今日小任务」），白底胶囊，可空。
  final String? tag;
  final int learned;
  final int total;

  /// 本科已得星星数、已掌握（3 星）知识点数；都为 0 时不显示。只传真实数据。
  final int stars;
  final int mastered;
  final VoidCallback onTap;

  /// 学科主插画（S-58-d 的 SubjectIllustration），放在右上角；缺省不显示。
  /// 放右上而不是右下，避免盖住底部「已学 N / M 课」。
  final Widget? illustration;

  /// 插画槽边长；宽屏卡片变矮后由首页放大（S-66-b）。
  final double illustrationSize;

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (learned / total).clamp(0.0, 1.0);
    final started = total > 0;
    final illuW = illustration != null ? illustrationSize + 8 : 0.0;
    // 窄卡（手机两列）：右上插画占掉大半宽度，册次放到底部整行、单元行不再让出插画宽度，
    // 星星挪到「掌握」行，避免「人教版…」「已学 6 / 70…」被截断、单元名被挤没。
    final compact = illustration != null && illustrationSize <= 64;
    final head = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(right: illuW),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        if (subtitle != null && !compact)
          Padding(
            padding: EdgeInsets.only(right: illuW),
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (tag != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: EdgeInsets.only(right: illuW),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(tag!,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: LxColors.subjectTextColor(subject))),
              ),
            ),
          ),
        ],
        if (unitName != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.only(right: compact ? 0 : illuW),
            child: Row(
              children: [
                if (unitThumb != null) ...[
                  SizedBox(width: 40, height: 40, child: unitThumb),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(unitName!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
    Widget starBadge() => Semantics(
      label: '星星 $stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, size: 16, color: Colors.white),
            const SizedBox(width: 2),
            Text('$stars',
                style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
    final showStars = started && stars > 0;
    final showMastered = started && mastered > 0;
    final foot = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (subtitle != null && compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Stack(
            children: [
              Container(height: 10, color: const Color(0x4DFFFFFF)),
              FractionallySizedBox(
                widthFactor: ratio,
                child: Container(height: 10, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                (!started && startLabel != null)
                    ? startLabel!
                    : lxProgressText(learned, total),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (showStars && !compact) ...[
              const SizedBox(width: 6),
              starBadge(),
            ],
          ],
        ),
        if (showMastered || (showStars && compact))
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(showMastered ? '掌握 $mastered 个知识点' : '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white)),
                ),
                if (showStars && compact) starBadge(),
              ],
            ),
          ),
      ],
    );
    return LxCard(
      onTap: onTap,
      large: true,
      padding: EdgeInsets.zero,
      gradient: LxColors.subjectGradient(subject),
      child: Stack(
        children: [
          if (background != null) ...[
            Positioned.fill(child: ExcludeSemantics(child: background!)),
            // 主题色渐变盖住底图：左（文字区）几乎不透明，右（插画区）略透出底图，白字对比 ≥4.5。
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      for (final (i, c)
                          in LxColors.subjectGradient(subject).colors.indexed)
                        c.withValues(alpha: i == 0 ? 0.95 : 0.86),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (illustration != null)
            Positioned(
              right: 8,
              top: 8,
              width: illustrationSize,
              height: illustrationSize,
              child: ExcludeSemantics(child: illustration!),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, c) {
                // 卡高固定时：科名在上、进度贴底（插画在右上，不压进度文字）；
                // 高度不限时（成长页）自然堆叠。
                if (c.hasBoundedHeight) {
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [head, foot],
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [head, const SizedBox(height: 14), foot],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 学科页教材横幅：渐变大卡，胶囊「版本 · 年级册 ▾」、当前单元名、上次学到、继续按钮。
class SubjectBanner extends StatelessWidget {
  const SubjectBanner({
    super.key,
    required this.subject,
    required this.unitTitle,
    required this.onContinue,
    this.textbookLabel,
    this.onPickTextbook,
    this.lastLearned,
    this.continueLabel = '继续学习',
    this.mascot,
  });

  final String subject;
  final String unitTitle;
  final String? textbookLabel;
  final VoidCallback? onPickTextbook;
  final String? lastLearned;
  final String continueLabel;
  final VoidCallback onContinue;

  /// 右下吉祥物（加油姿势）；缺省不显示。
  final Widget? mascot;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(subject);
    return LxCard(
      large: true,
      padding: EdgeInsets.zero,
      gradient: LxColors.subjectGradient(subject),
      child: Stack(
        children: [
          if (mascot != null)
            Positioned(
              right: 8,
              bottom: 8,
              width: 88,
              height: 88,
              child: ExcludeSemantics(child: mascot!),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (textbookLabel != null)
                  GestureDetector(
                    onTap: onPickTextbook,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '$textbookLabel ▾',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  unitTitle,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                if (lastLearned != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '上次学到：$lastLearned',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                _Pressable(
                  onTap: onContinue,
                  semanticLabel: continueLabel,
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 120,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: color),
                        const SizedBox(width: 4),
                        Text(
                          continueLabel,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 单元/课卡状态。
enum UnitStatus { notStarted, inProgress, done, locked }

/// 单元/课卡：左缩略图（学科浅底）、名称、「N 课 · 状态」、星级、状态标签、可选三盏灯。
class UnitTile extends StatelessWidget {
  const UnitTile({
    super.key,
    required this.subject,
    required this.title,
    required this.onTap,
    this.thumbnail,
    this.lessonCount,
    this.status = UnitStatus.notStarted,
    this.stars,
    this.current = false,
    this.lights,
    this.detail,
    this.fullWidth = false,
    this.lightsApplicable,
    this.unlockAll = lessonUnlockAllBuild,
  });

  /// true：不按 [maxRowWidth] 封顶，铺满所在列（放在双栏的左栏里时用）。
  final bool fullWidth;

  /// 副行文字（如「已完成 2 / 3 课」）；不为空时代替默认的「N 课 · 状态」。
  final String? detail;

  /// [学, 练, 闯] 三盏灯各自是否存在（来自 LessonLampState.applicableFlags）；
  /// 不存在的灯整个不画（如没有闯的课只显示学、练两盏）。null＝全部存在。
  final List<bool>? lightsApplicable;

  /// 测试站（LELEXUE_UNLOCK_ALL）：不显示锁，未开放的单元也可点。
  final bool unlockAll;

  final String subject;
  final String title;
  final Widget? thumbnail;
  final int? lessonCount;
  final UnitStatus status;

  /// 0～3；null 不显示星级。
  final int? stars;
  final bool current;
  final VoidCallback? onTap;

  /// 学、练、闯三盏灯（true 为亮）；null 不显示。
  final List<bool>? lights;

  String get _statusText => switch (status) {
    UnitStatus.notStarted => '未开始',
    UnitStatus.inProgress => '进行中',
    UnitStatus.done => '已完成',
    UnitStatus.locked => '未开放',
  };

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(subject);
    final locked = status == UnitStatus.locked && !unlockAll;
    final tag = switch (status) {
      UnitStatus.done => (LxColors.correctBg, LxColors.correct),
      UnitStatus.inProgress => (LxColors.subjectTint(subject), color),
      _ => (const Color(0xFFEEF1F8), LxColors.textSecondary),
    };
    final card = LxCard(
      onTap: locked ? null : onTap,
      outlineColor: current ? color.withValues(alpha: 0.35) : null,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: LxColors.subjectTint(subject),
              borderRadius: BorderRadius.circular(14),
            ),
            child: thumbnail,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                // 状态只写一处：有右侧状态标签时副行不再重复；锁定时右侧是锁图标，副行写「未开放」。
                if ((detail ??
                        (lessonCount != null || locked
                            ? [
                                if (lessonCount != null) '$lessonCount 课',
                                if (locked) _statusText,
                              ].join(' · ')
                            : null)) !=
                    null)
                  Text(
                    detail ??
                        [
                          if (lessonCount != null) '$lessonCount 课',
                          if (locked) _statusText,
                        ].join(' · '),
                    style: const TextStyle(
                      fontSize: 14,
                      color: LxColors.textSecondary,
                    ),
                  ),
                if (stars != null) LxStars(count: stars!),
                if (lights != null)
                  _Lights(
                    on: lights!,
                    applicable: lightsApplicable,
                    color: color,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (locked)
            const Icon(
              Icons.lock_rounded,
              size: 20,
              color: LxColors.textSecondary,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: tag.$1,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: tag.$2,
                ),
              ),
            ),
        ],
      ),
    );
    final row = locked ? Opacity(opacity: 0.55, child: card) : card;
    // 宽屏行宽 ≤560，状态标签紧随标题，文字与标签间距不超过 48。
    return LayoutBuilder(
      builder: (context, c) => (fullWidth || c.maxWidth <= maxRowWidth)
          ? row
          : Align(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: ConstrainedBox(
                key: const Key('unit-tile-capped'),
                constraints: const BoxConstraints(maxWidth: maxRowWidth),
                child: row,
              ),
            ),
    );
  }

  /// 列表行最大宽。
  static const double maxRowWidth = 560;
}

/// 静态三星：实心阳光黄，未得星灰（不闪）。
class LxStars extends StatelessWidget {
  const LxStars({
    super.key,
    required this.count,
    this.total = 3,
    this.size = 16,
  });

  final int count;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count 星',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Icon(
            Icons.star_rounded,
            size: size,
            color: i < count ? LxColors.sun : LxColors.starOff,
          ),
      ],
    ),
  );
}

class _Lights extends StatelessWidget {
  const _Lights({required this.on, required this.color, this.applicable});

  final List<bool> on;
  final List<bool>? applicable;
  final Color color;

  static const _names = ['学', '练', '闯'];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < on.length && i < 3; i++)
          if (applicable == null || i >= applicable!.length || applicable![i])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on[i] ? color : LxColors.starOff,
                ),
                child: Text(
                  _names[i],
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
      ],
    ),
  );
}

/// 学→练→闯环节指示条（S-76-c）：默认只是指示（不可点，读屏播报「第几步，共三步」）；
/// 传 [onSelect] 时才可点，点击跳到对应环节，各科行为一致。
/// [showHints] 为真（且没传 [onSelect]）时（S-80-b）：未解锁的药丸带小锁；点药丸在药丸正下方
/// 出提示气泡并停留 [hintDuration]，同时「该先做」的当前药丸脉冲亮边。
class LessonPhaseStrip extends StatefulWidget {
  const LessonPhaseStrip({
    super.key,
    required this.subject,
    required this.phase,
    this.onSelect,
    this.showHints = false,
    this.lockedSlots = const {},
    this.hiddenSlots = const {},
    this.unlockAll = lessonUnlockAllBuild,
  });

  /// 本课不存在的环节（如没有闯）：药丸整个不出现，不是灰色或锁住。
  final Set<int> hiddenSlots;

  /// 测试站：不画锁、不弹锁提示。
  final bool unlockAll;

  /// 带小锁的药丸序号（0 学、1 练、2 闯）；只画锁，点击由 [onSelect] 自行处理。
  final Set<int> lockedSlots;

  /// 提示气泡停留时长（走查要求至少 2.5 秒）。
  static const hintDuration = Duration(milliseconds: 3000);

  final String subject;
  final int phase;
  final ValueChanged<int>? onSelect;
  final bool showHints;

  bool _showLock(int i) =>
      !unlockAll && ((showHints && i > phase) || lockedSlots.contains(i));

  @override
  State<LessonPhaseStrip> createState() => _LessonPhaseStripState();
}

class _LessonPhaseStripState extends State<LessonPhaseStrip>
    with SingleTickerProviderStateMixin {
  final _links = List.generate(3, (_) => LayerLink());
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  OverlayEntry? _entry;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _entry?.remove();
    _entry = null;
    _pulse.dispose();
    super.dispose();
  }

  void _hideHint() {
    _timer?.cancel();
    _entry?.remove();
    _entry = null;
    _pulse.stop();
    if (mounted) setState(() {});
  }

  void _tap(int i) {
    if (widget.onSelect != null) {
      widget.onSelect!(i);
      return;
    }
    if (!widget.showHints || widget.unlockAll) return;
    final hint = LessonScaffold.phaseHint(i, widget.phase.clamp(0, 2));
    if (hint == null) return;
    _entry?.remove();
    _entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        child: CompositedTransformFollower(
          link: _links[i],
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: const Offset(0, 6),
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: Container(
                key: const Key('lesson-phase-hint'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF263238),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 8),
                  ],
                ),
                child: Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_entry!);
    _pulse.repeat(reverse: true);
    _timer?.cancel();
    _timer = Timer(LessonPhaseStrip.hintDuration, _hideHint);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final phase = widget.phase;
    final color = LxColors.subjectColor(subject);
    final interactive = widget.onSelect != null || widget.showHints;
    final hinting = _entry != null;
    final shown = [
      for (var i = 0; i < 3; i++)
        if (!widget.hiddenSlots.contains(i)) i,
    ];
    return Row(
      children: [
        for (final i in shown)
          Expanded(
            child: Semantics(
              button: interactive,
              selected: i == phase,
              label:
                  '第 ${shown.indexOf(i) + 1} 步，共 ${shown.length} 步：${LessonScaffold.phases[i]}'
                  '${i == phase
                      ? "，当前"
                      : i < phase
                      ? "，已完成"
                      : widget._showLock(i)
                      ? "，未解锁"
                      : ""}',
              excludeSemantics: true,
              child: CompositedTransformTarget(
                link: _links[i],
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: interactive ? () => _tap(i) : null,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) => Container(
                      key: Key('lesson-phase-$i'),
                      height: 32,
                      margin: EdgeInsets.only(right: i != shown.last ? 8 : 0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == phase
                            ? color
                            : i < phase
                            ? LxColors.subjectTint(subject)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: hinting && i == phase
                            ? Border.all(
                                color: const Color(0xFFFFB300),
                                width: 2 + 2 * _pulse.value,
                              )
                            : null,
                      ),
                      child: child,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget._showLock(i))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.lock_rounded,
                              key: Key('lesson-phase-lock-$i'),
                              size: 14,
                              color: LxColors.subjectTextColor(subject),
                            ),
                          ),
                        Text(
                          LessonScaffold.phases[i],
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: i == phase
                                ? Colors.white
                                : LxColors.subjectTextColor(subject),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 课内外框（§5.4）：顶栏（✕、课名·环节、右槽）、学→练→闯分段条、进度、题干区、反馈面板插槽。
class LessonScaffold extends StatelessWidget {
  const LessonScaffold({
    super.key,
    required this.subject,
    required this.title,
    required this.onClose,
    required this.body,
    this.phase = 0,
    this.step = 0,
    this.total = 0,
    this.stepUnit = '题',
    this.trailing,
    this.feedback,
    this.report,
    this.onPhaseSelect,
    this.hiddenPhases = const {},
    this.progressTrailing,
    this.contentMaxWidth,
  });

  /// 版心最大宽；缺省按 [LxContentFrame] 的标准（≥1000 为 1200）。
  /// 宽屏要一屏放下左右两栏的课页（如物理学页）可放宽。
  final double? contentMaxWidth;

  /// 本课不存在的环节序号（如没有闯：{2}）。登记了 [LessonPhaseNav] 时以其 states 为准。
  final Set<int> hiddenPhases;

  /// 进度条右侧「第 N / M 题」后面的插槽（如「跳到要点」小按钮）；null 不显示，默认外观不变。
  /// 只在有进度条（[total] > 0）时显示。
  final Widget? progressTrailing;

  /// 页头进度「第 N / M ▢」里的量词（题、屏、组、关…）。进度只在页头画一处，页内不再重复。
  final String stepUnit;

  static const phases = ['学', '练', '闯'];

  /// 点学/练/闯药丸的回调；没接时走默认提示（S-80-a）。
  final ValueChanged<int>? onPhaseSelect;

  static String? phaseHint(int tapped, int current) {
    if (tapped == current) return null;
    if (tapped < current) return '这一步已完成';
    return tapped == 1 ? '先学完再练' : '先练完再闯';
  }

  final String subject;
  final String title;
  final VoidCallback onClose;

  /// 当前环节 0＝学、1＝练、2＝闯。
  final int phase;
  final int step;
  final int total;
  final Widget? trailing;
  final Widget body;

  /// 底部反馈面板（FeedbackSheet），不遮题干。
  final Widget? feedback;

  /// 顶栏「报告问题」入口（FeedbackButton，S-72-b）；放在标题与右槽之间，不挡题干与操作区。
  final Widget? report;

  /// 环节条：各科传了 [onPhaseSelect] 用旧行为；否则课页登记了 [LessonPhaseNav] 就用共用胶囊
  /// （能点就切换、锁住提示还差什么、玩到一半先确认）；都没有时走默认提示条。
  Widget _phaseBar(BuildContext context) {
    if (onPhaseSelect != null) {
      return LessonPhaseStrip(
        subject: subject,
        phase: phase,
        onSelect: onPhaseSelect,
        hiddenSlots: hiddenPhases,
      );
    }
    final nav = LessonPhaseNav.active;
    if (nav == null) {
      return LessonPhaseStrip(
        subject: subject,
        phase: phase,
        showHints: true,
        hiddenSlots: hiddenPhases,
      );
    }
    return LessonPhaseTabs(
      subject: subject,
      current: phase.clamp(0, 2),
      states: nav.states(),
      unlockAll: nav.unlockAll,
      extraLock: nav.extraLock,
      // 有题数的按进度判断；没传题数的玩法页无法得知，玩法环节（练、闯）一律当作进行中。
      isMidPlay: () => total > 0 ? step > 0 && step < total : phase >= 1,
      onSelect: (slot) => nav.select(context, slot),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (step / total).clamp(0.0, 1.0);
    return Scaffold(
      backgroundColor: LxColors.background,
      body: SafeArea(
        child: LxContentFrame(
          maxWidth: contentMaxWidth,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    LxIconButton(
                      key: const Key('lesson-close'),
                      icon: Icons.arrow_back_rounded,
                      tooltip: '返回',
                      onPressed: onClose,
                    ),
                    Expanded(
                      child: LessonTitleText(
                        '$title · ${phases[phase.clamp(0, 2)]}',
                      ),
                    ),
                    if (report != null) report!,
                    SizedBox(
                      width: 48,
                      child: trailing == null ? null : Center(child: trailing),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _phaseBar(context),
              ),
              if (total > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: LessonProgressBar(
                          subject: subject,
                          ratio: ratio,
                          showCursor: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '第 ${step.clamp(0, total)} / $total $stepUnit',
                        style: const TextStyle(
                          fontSize: 14,
                          color: LxColors.textSecondary,
                        ),
                      ),
                      if (progressTrailing != null) ...[
                        const SizedBox(width: 8),
                        progressTrailing!,
                      ],
                    ],
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(16 * LxContentFrame.scaleOf(context)),
                  child: body,
                ),
              ),
              if (feedback != null) feedback!,
            ],
          ),
        ),
      ),
    );
  }
}

/// 课页页头标题：最多两行，放不下再逐档缩小字号（20→12），不省略、不丢字。
/// 缩到 12 仍放不下时不再限行数，宁可多一行也不截断。
class LessonTitleText extends StatelessWidget {
  const LessonTitleText(this.text, {super.key});

  final String text;

  static const sizes = <double>[20, 18, 16, 14, 12];

  static TextStyle _style(double size) => TextStyle(
    fontFamily: LxTheme.fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: LxColors.text,
  );

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        double chosen = sizes.last;
        var limit = false;
        for (final size in sizes) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: DefaultTextStyle.of(context).style
                  .merge(_style(size))
                  .copyWith(
                    fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                  ),
            ),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 2,
          )..layout(maxWidth: c.maxWidth.isFinite ? c.maxWidth : 10000);
          final over = tp.didExceedMaxLines;
          tp.dispose();
          if (!over) {
            chosen = size;
            limit = true;
            break;
          }
        }
        return Text(
          text,
          key: const Key('lesson-scaffold-title'),
          textAlign: TextAlign.center,
          maxLines: limit ? 2 : null,
          overflow: TextOverflow.visible,
          style: _style(chosen),
        );
      },
    );
  }
}

/// 选项卡状态。
enum ChoiceState { normal, selected, correct }

/// 答题选项大卡：白底、圆角 20、底部 4 像素浅灰边；选中描学科色，答对描绿；答错不描红（v1 §5）。
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.subject,
    required this.label,
    required this.onTap,
    this.image,
    this.state = ChoiceState.normal,
  });

  final String subject;
  final String label;
  final Widget? image;
  final ChoiceState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final border = switch (state) {
      ChoiceState.normal => null,
      ChoiceState.selected => LxColors.subjectColor(subject),
      ChoiceState.correct => LxColors.correct,
    };
    return _Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: LxColors.tileEdge,
          borderRadius: BorderRadius.circular(LxTheme.cardRadius),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: state == ChoiceState.correct
                ? LxColors.correctBg
                : Colors.white,
            borderRadius: BorderRadius.circular(LxTheme.cardRadius),
            border: border == null ? null : Border.all(color: border, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (image != null) ...[
                SizedBox(height: 80, child: image),
                const SizedBox(height: 8),
              ],
              // 读屏：整块已有 semanticLabel，里面的文字不再重复读一遍。
              ExcludeSemantics(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 底部反馈面板：答对（浅绿，自动下一题）、答错讲解（浅黄，「我知道了」，不出红叉）。
class FeedbackSheet extends StatelessWidget {
  const FeedbackSheet._({
    super.key,
    required this.correctAnswer,
    required this.title,
    required this.message,
    this.mascot,
    this.onContinue,
  });

  const FeedbackSheet.correct({Key? key, String message = '', Widget? mascot})
    : this._(
        key: key,
        correctAnswer: true,
        title: '✓ 答对了！',
        message: message,
        mascot: mascot,
      );

  const FeedbackSheet.explain({
    Key? key,
    required String message,
    required VoidCallback onContinue,
    String title = '我们一起看看',
    Widget? mascot,
  }) : this._(
         key: key,
         correctAnswer: false,
         title: title,
         message: message,
         mascot: mascot,
         onContinue: onContinue,
       );

  final bool correctAnswer;
  final String title;
  final String message;
  final Widget? mascot;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
    decoration: BoxDecoration(
      color: correctAnswer ? LxColors.correctBg : LxColors.explainBg,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (mascot != null) ...[
              SizedBox(width: 56, height: 56, child: mascot),
              const SizedBox(width: 12),
            ],
            Expanded(
              // S-76-d：反馈标题与讲解合成一条 liveRegion，读屏弹出即读。
              child: Semantics(
                liveRegion: true,
                container: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SheetCue(
                      correct: correctAnswer,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: correctAnswer
                              ? LxColors.correct
                              : LxColors.text,
                        ),
                      ),
                    ),
                    if (message.isNotEmpty)
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 16,
                          color: LxColors.text,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (onContinue != null) ...[
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('feedback-continue'),
            label: '我知道了',
            onPressed: onContinue,
          ),
        ],
      ],
    ),
  );
}

/// 反馈面板的视听提示（S-73-b）：标题弹跳（答对）或抖动（答错）、播放默认音效，
/// 静音或无后端时显示「声音已关闭」小标；系统减少动画时不做动效。
class _SheetCue extends StatefulWidget {
  const _SheetCue({required this.correct, required this.child});
  final bool correct;
  final Widget child;

  @override
  State<_SheetCue> createState() => _SheetCueState();
}

class _SheetCueState extends State<_SheetCue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  bool _silent = true;

  @override
  void initState() {
    super.initState();
    final s = FeedbackSound.instance;
    // 没有默认实例（单独运行的子科目）时不加小标，免得所有页面凭空多一行。
    _silent = s != null && !s.settings.audible;
    _c.forward();
    _play(s);
  }

  Future<void> _play(FeedbackSound? s) async {
    if (s == null) return;
    final ok = await s.play(
      widget.correct ? FeedbackTone.correct : FeedbackTone.wrong,
    );
    if (mounted) setState(() => _silent = !ok);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = reduce ? 1.0 : _c.value;
            if (widget.correct) {
              final k = 1 + 0.12 * (t < 0.5 ? t * 2 : (1 - t) * 2);
              return Transform.scale(
                scale: k,
                alignment: Alignment.centerLeft,
                child: child,
              );
            }
            // 衰减正弦：t=0 与 t=1 都在原位，首帧不跳位。
            final dx = (1 - t) * 8 * math.sin(t * 24);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: widget.child,
        ),
        if (_silent)
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_off, size: 16, color: LxColors.text),
              Text(
                ' 声音已关闭',
                key: Key('feedback-silent-hint'),
                style: TextStyle(fontSize: 12, color: LxColors.text),
              ),
            ],
          ),
      ],
    );
  }
}

/// 结算页框架 v2（接口兼容 [SettlementFrame]）：浅橙背景、肯定话 26 粗、学会的知识点、道理、奖励、两个按钮。
class ResultScaffold extends StatelessWidget {
  const ResultScaffold({
    super.key,
    required this.learnedNames,
    required this.onPrimary,
    required this.onGrowth,
    this.principle,
    this.rewardLine,
    this.primaryLabel = '再来一组',
    this.mascot,
    this.bottomBarHeight = 0,
  });

  /// 外层固定底栏的高度；内容底部留白 = 底栏高 + 16，列表最后一行不被遮住。
  final double bottomBarHeight;

  final List<String> learnedNames;
  final String? principle;
  final String? rewardLine;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onGrowth;

  /// 开心姿势吉祥物大图；缺省不显示。
  final Widget? mascot;

  static const int maxShown = 3;

  @override
  Widget build(BuildContext context) {
    final n = learnedNames.length;
    final headline = n > 0 ? '这组你学会了 $n 个' : '你又练了一遍';
    final shown = learnedNames.take(maxShown).toList();
    final rest = n - shown.length;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9D6), LxColors.background],
        ),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: LxTheme.contentWidthFor(MediaQuery.sizeOf(context).width),
          ),
          child: LxTheme.ultraScaled(context, SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomBarHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mascot != null) SizedBox(height: 140, child: mascot),
                const SizedBox(height: 8),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                const Center(child: LxStars(count: 3, size: 40)),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in shown) _Pill(text: name, star: true),
                    if (rest > 0) _Pill(text: '还有 $rest 个'),
                  ],
                ),
                if (principle != null && principle!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  LxCard(
                    color: LxColors.explainBg,
                    child: Text(
                      '你刚才用到的道理：$principle',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                ],
                if (rewardLine != null && rewardLine!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    rewardLine!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: LxColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                LxButton.primary(label: primaryLabel, onPressed: onPrimary),
                const SizedBox(height: 12),
                LxButton.secondary(label: '看看成长', onPressed: onGrowth),
              ],
            ),
          )),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.star = false});

  final String text;
  final bool star;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: LxColors.cardShadow,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (star) const Icon(Icons.star_rounded, size: 18, color: LxColors.sun),
        if (star) const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 16, color: LxColors.text)),
      ],
    ),
  );
}

/// 空状态、出错：插画槽（吉祥物对应姿势）＋一句话＋可选一个按钮。
class LxEmptyState extends StatelessWidget {
  const LxEmptyState({
    super.key,
    required this.message,
    this.illustration,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final Widget? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null)
            SizedBox(width: 160, height: 160, child: illustration),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: LxColors.textSecondary),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: 240,
              child: LxButton.primary(label: actionLabel!, onPressed: onAction),
            ),
          ],
        ],
      ),
    ),
  );
}

/// 静态骨架灰块（不闪烁）；超过 1 秒才显示，之前为空。
class LxSkeleton extends StatefulWidget {
  const LxSkeleton({
    super.key,
    this.height = 80,
    this.width,
    this.delay = const Duration(seconds: 1),
  });

  final double height;
  final double? width;
  final Duration delay;

  @override
  State<LxSkeleton> createState() => _LxSkeletonState();
}

class _LxSkeletonState extends State<LxSkeleton> {
  bool _show = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _show = true;
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _show = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    height: widget.height,
    child: _show
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE6EAF4),
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
            ),
          )
        : null,
  );
}

/// 圆角 16 填充输入框：浅灰底、无下划线、左侧图标；错误提示在框下方一行红褐字，不弹窗。
class LxTextField extends StatelessWidget {
  const LxTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 18, color: LxColors.text),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: LxColors.textSecondary),
          prefixIcon: icon == null
              ? null
              : Icon(icon, color: LxColors.textSecondary),
          filled: true,
          fillColor: const Color(0xFFEEF1F8),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      if (errorText != null && errorText!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            errorText!,
            key: const Key('lx-field-error'),
            style: const TextStyle(fontSize: 14, color: LxColors.error),
          ),
        ),
    ],
  );
}

/// 课内进度条：吉祥物头像游标（S-58-e）。
/// 静态定位、无动画、无闪烁（0043），因此天然跟随「减少动效」；头像缺图时回退为圆点。
class LessonProgressBar extends StatelessWidget {
  const LessonProgressBar({
    super.key,
    required this.subject,
    required this.ratio,
    this.showCursor = true,
  });

  final String subject;
  final double ratio;
  final bool showCursor;

  static const double cursorSize = 28;

  @override
  Widget build(BuildContext context) {
    final r = ratio.clamp(0.0, 1.0);
    return SizedBox(
      height: cursorSize,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final left = (w * r - cursorSize / 2).clamp(0.0, w - cursorSize);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Stack(
                  children: [
                    Container(height: 10, color: LxColors.tileEdge),
                    FractionallySizedBox(
                      widthFactor: r,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          gradient: LxColors.subjectGradient(subject),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (showCursor)
                Positioned(
                  key: const Key('lesson-cursor'),
                  left: left,
                  top: 0,
                  width: cursorSize,
                  height: cursorSize,
                  child: SvgPicture.asset(
                    brandAssetPath('logo_avatar'),
                    package: 'shared',
                    width: cursorSize,
                    height: cursorSize,
                    excludeFromSemantics: true,
                    placeholderBuilder: (_) => const SizedBox.shrink(),
                    errorBuilder: (_, __, ___) => _cursorDot(subject),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _cursorDot(String subject) => Center(
    child: Container(
      key: const Key('lesson-cursor-dot'),
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: LxColors.subjectColor(subject),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    ),
  );
}
