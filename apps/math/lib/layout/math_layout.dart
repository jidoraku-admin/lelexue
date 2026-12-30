// 数学统一布局（MA-44-b，五科口径）：宽屏内容区最大宽 840 居中；
// 目录/课/关卡入口用左对齐卡片；作答选项（共通 ChoiceTile）高≥48，手机单列、宽屏两列。
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ux_labels.dart';
import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxCard, LxColors, LxTheme, SceneAssets;

/// 视觉 v2 顶栏：v2 底色、无阴影与滚动着色、标题加粗用 v2 文字色。
/// 把 Material 自带的英文「Back」换成「返回」：只改返回按钮的提示和读屏文字。
class _BackZh extends DefaultMaterialLocalizations {
  const _BackZh();
  @override
  String get backButtonTooltip => UxLabels.back;
}

class _BackZhDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _BackZhDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture<MaterialLocalizations>(const _BackZh());
  @override
  bool shouldReload(covariant LocalizationsDelegate<MaterialLocalizations> o) =>
      false;
}

/// 页间「返回」：仍是系统返回按钮（手势、测试里的 pageBack 照常），提示和读屏文字写「返回」，
/// 不留英文 Back；没有上一页时不显示。
class MathBackButton extends StatelessWidget {
  const MathBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Navigator.canPop(context)) return const SizedBox.shrink();
    return Localizations.override(
      context: context,
      delegates: const [_BackZhDelegate()],
      child: const BackButton(key: Key('math-back')),
    );
  }
}

AppBar mathAppBar(String title, {List<Widget>? actions}) => AppBar(
  leading: const MathBackButton(),
  actions: actions,
  title: Text(
    title,
    style: const TextStyle(fontWeight: FontWeight.w800, color: LxColors.text),
  ),
  backgroundColor: LxColors.background,
  surfaceTintColor: LxColors.background,
  elevation: 0,
  scrolledUnderElevation: 0,
);

/// 视觉 v2 提示条：圆角、v2 文字色底，不用默认灰黑方条。
SnackBar mathToast(String text, {Key? key}) => SnackBar(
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

const double mathMaxContentWidth = 840;
const double mathTwoColumnBreakpoint = 600;

/// 把子内容限制在最大宽 840 并水平居中。
class MathContentWidth extends StatelessWidget {
  const MathContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: mathMaxContentWidth),
      child: child,
    ),
  );
}

/// 数学包内的 SVG 资源：hub 引用时在 packages/lelexue_math/ 下，独立运行时在本包路径下，两处都试。
class MathSvg extends StatelessWidget {
  const MathSvg(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.errorBuilder,
  });

  final String path;
  final double? width;
  final double? height;
  final Widget Function(BuildContext, Object, StackTrace)? errorBuilder;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    path,
    package: 'lelexue_math',
    width: width,
    height: height,
    errorBuilder: (c, e, st) => SvgPicture.asset(
      path,
      width: width,
      height: height,
      errorBuilder: errorBuilder,
    ),
  );
}

/// 练习页骨架：题面可滚动，操作按钮（检查/下一题等）固定在底部，
/// 任何屏高（含 360×640 小屏）下按钮都在屏内，孩子不会以为卡住。
/// 出现或内容变化时，把自己滚进可见区（反馈文字别被固定按钮挡在屏外）。
class MathEnsureVisible extends StatefulWidget {
  const MathEnsureVisible({
    super.key,
    required this.child,
    this.enabled = true,
  });
  final Widget child;

  /// 为 false 时只是个透明外壳，不滚动。
  final bool enabled;

  @override
  State<MathEnsureVisible> createState() => _MathEnsureVisibleState();
}

class _MathEnsureVisibleState extends State<MathEnsureVisible> {
  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && widget.enabled) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  });

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(MathEnsureVisible old) {
    super.didUpdateWidget(old);
    _show();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class MathPinnedActions extends StatefulWidget {
  const MathPinnedActions({
    super.key,
    required this.content,
    required this.actions,
    this.horizontal = 24,
    this.header,
    this.controller,
    this.topPadding,
    this.bottomPadding = 24,
  });

  final Widget content;
  final Widget actions;

  /// 给了控制器就在滚动区右侧常显滚动条（矮屏上提示「下面还有」）。
  final ScrollController? controller;

  /// 滚动区上留白；不给就按有无 [header] 取 12 或 24。
  final double? topPadding;

  /// 滚动区下留白。
  final double bottomPadding;

  /// 固定在顶部、不随内容滚动的部分（如题号和题干），反馈出现时题干不会滚出屏。
  final Widget? header;

  /// 内容区左右留白；窄屏上并排多列时可调小。
  final double horizontal;

  @override
  State<MathPinnedActions> createState() => _MathPinnedActionsState();
}

class _MathPinnedActionsState extends State<MathPinnedActions> {
  // MA-301：内容缩短（反馈消失、重新排）而滚动位置被回弹时，读屏语义矩形会停在旧位置
  // （偏差 −55～+104px，点读屏会点偏）。检测到「滚动区变短」就换滚动区的 key，整个重建。
  int _epoch = 0;
  double _lastMax = 0;

  bool _onMetrics(ScrollMetricsNotification n) {
    final max = n.metrics.maxScrollExtent;
    final shrunk = max < _lastMax - 0.5;
    _lastMax = max;
    if (shrunk) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _epoch++);
      });
    }
    return false;
  }

  Widget _maybeScrollbar(Widget child) => widget.controller == null
      ? child
      : Scrollbar(
          controller: widget.controller,
          thumbVisibility: true,
          child: child,
        );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (widget.header != null)
        // 不透明底：内容滚到题干下面时不和题干文字叠在一起。
        ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              widget.horizontal,
              16,
              widget.horizontal,
              8,
            ),
            child: widget.header,
          ),
        ),
      Expanded(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetrics,
          child: _maybeScrollbar(
            SingleChildScrollView(
              key: ValueKey('math-pinned-scroll-$_epoch'),
              controller: widget.controller,
              padding: EdgeInsets.fromLTRB(
                widget.horizontal,
                widget.topPadding ?? (widget.header == null ? 24 : 12),
                widget.horizontal,
                widget.bottomPadding,
              ),
              child: widget.content,
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
        child: widget.actions,
      ),
    ],
  );
}

/// 左对齐入口卡片（视觉 v2，MA-50-b）：白卡柔阴影、左侧数学浅底图标块、
/// 标题≥16、副标题≥13、行高≥56，右侧显示星级或进度；不再用 Material 默认描边卡片。
class MathEntryCard extends StatelessWidget {
  const MathEntryCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.thumb,
    this.thumbFallback,
    this.sceneUnit,
    this.trailingKey,
    this.bottom,
    this.onTap,
    this.locked = false,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final IconData? leading;

  /// 单元缩略图（SVG 资源路径，MA-66）；有则替代 [leading] 图标块，读不到回退 [thumbFallback]。
  final String? thumb;
  final String? thumbFallback;

  /// 单元序号：登记了该单元场景图时，缩略图改用场景图（SceneAssets.unit）。
  final int? sceneUnit;
  final Key? trailingKey;

  /// 标题与副标题下方的附加内容（如课站点的三盏灯）。
  final Widget? bottom;
  final VoidCallback? onTap;

  /// 未开放：降低不透明度（仍可点，点开给提示）。
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor('math');
    final card = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LxCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              if (thumb != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    key: const Key('entry-thumb'),
                    width: 48,
                    height: 48,
                    child: SceneAssets.unitThumb(
                          'math',
                          sceneUnit,
                        ) ??
                        MathSvg(
                          thumb!,
                          width: 48,
                          height: 48,
                          errorBuilder: (context, error, stack) =>
                              thumbFallback == null
                              ? Icon(leading ?? Icons.menu_book, color: color)
                              : MathSvg(thumbFallback!),
                        ),
                  ),
                ),
                const SizedBox(width: 12),
              ] else if (leading != null) ...[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: LxColors.subjectTint('math'),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(leading, color: color),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: LxColors.textSecondary,
                        ),
                      ),
                    ?bottom,
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailing!,
                  key: trailingKey,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: LxColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
    return locked ? Opacity(opacity: 0.55, child: card) : card;
  }
}

/// 选项区：窄屏单列，宽屏（≥600）两列。
class MathOptionGrid extends StatelessWidget {
  const MathOptionGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= mathTwoColumnBreakpoint;
        final w = two ? (c.maxWidth - 12) / 2 : c.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [for (final ch in children) SizedBox(width: w, child: ch)],
        );
      },
    );
  }
}

/// 题目数据加载中/失败时的 v2 外框（MA-50-b）：共通 LessonScaffold，不再裸 Center。
Widget mathLoadFrame(
  BuildContext context,
  Widget body, {
  String title = '加载题目',
}) => LessonScaffold(
  subject: 'math',
  title: title,
  onClose: () => Navigator.of(context).maybePop(),
  body: body,
);
