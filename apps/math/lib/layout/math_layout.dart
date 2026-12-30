// 数学统一布局（MA-44-b，五科口径）：宽屏内容区最大宽 840 居中；
// 目录/课/关卡入口用左对齐卡片；作答选项（共通 ChoiceTile）高≥48，手机单列、宽屏两列。
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxCard, LxColors, LxTheme, SceneAssets;

/// 视觉 v2 顶栏：v2 底色、无阴影与滚动着色、标题加粗用 v2 文字色。
AppBar mathAppBar(String title, {List<Widget>? actions}) => AppBar(
  actions: actions,
  // 标题长时最多两行显示全，不再变成省略号。
  toolbarHeight: 64,
  title: Text(
    title,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      fontSize: 18,
      height: 1.2,
      fontWeight: FontWeight.w800,
      color: LxColors.text,
    ),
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
  const MathEnsureVisible({super.key, required this.child});
  final Widget child;

  @override
  State<MathEnsureVisible> createState() => _MathEnsureVisibleState();
}

class _MathEnsureVisibleState extends State<MathEnsureVisible> {
  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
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

class MathPinnedActions extends StatelessWidget {
  const MathPinnedActions({
    super.key,
    required this.content,
    required this.actions,
    this.horizontal = 24,
    this.header,
  });

  final Widget content;
  final Widget actions;

  /// 固定在顶部、不随内容滚动的部分（如题号和题干），反馈出现时题干不会滚出屏。
  final Widget? header;

  /// 内容区左右留白；窄屏上并排多列时可调小。
  final double horizontal;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (header != null)
        // 不透明底：内容滚到题干下面时不和题干文字叠在一起。
        ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 8),
            child: header,
          ),
        ),
      Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontal,
            header == null ? 24 : 12,
            horizontal,
            24,
          ),
          child: content,
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
        child: actions,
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
    this.sceneLesson,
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

  /// （单元序号，课序号）：登记了该课情景图时，缩略图用这张图（比单元图更贴本课）。
  final (int, int)? sceneLesson;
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
              if (sceneLesson != null &&
                  (SceneAssets.lessonPath('math', sceneLesson!.$1, sceneLesson!.$2) != null ||
                      (sceneLesson!.$1 == 7 && SceneAssets.unitPath('math', 7) != null))) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    key: const Key('entry-lesson-thumb'),
                    width: 88,
                    height: 52,
                    // 没有本课情景图（如第 7 单元）：用单元图，按课序横向裁不同的一块。
                    child: SceneAssets.lesson(
                          'math',
                          sceneLesson!.$1,
                          sceneLesson!.$2,
                        ) ??
                        SceneAssets.unit(
                          'math',
                          sceneLesson!.$1,
                          alignment: Alignment(
                            -0.6 + 0.4 * ((sceneLesson!.$2 - 1) % 4),
                            0.3,
                          ),
                        ),
                  ),
                ),
                const SizedBox(width: 12),
              ] else if (thumb != null) ...[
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
          alignment: WrapAlignment.center,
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
