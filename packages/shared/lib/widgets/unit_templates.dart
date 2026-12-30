/// 五科共用的「单元页 / 课卡 / 课页步骤」版面模板（数学新版抽出，S-43 共用模板）。
///
/// 只收数据和回调：不读本科题库或课程目录，不含任何学科文案；各科自己把横幅、课卡、
/// 步骤卡拼好传进来，本文件只管排版（宽屏/手机的排法、最大宽度、间距）。
library unit_templates;

import 'package:material_ui/material_ui.dart';

import 'lx_frame.dart';
import 'lx_ui.dart';

/// 宽屏判定宽度：≥900 用左右并排的宽屏排法。
const double kTemplateWideBreakpoint = 900;

/// 手机排法下内容最大宽度。
const double kTemplatePhoneMaxWidth = 840;

/// 一张「入口卡」：左边 [lead]（缩略图或图标块），中间标题/副标题/[bottom]，右边 [trailing] 文字和箭头。
///
/// 用法（课卡）：
/// ```dart
/// LessonEntryCard(
///   subject: 'chemistry',
///   lead: LessonEntryCard.thumb(SceneAssets.lesson('chemistry', 1, 2)!),
///   title: '第 2 课 氧气', subtitle: '本课学习目标一句话',
///   trailing: '★★', onTap: open,
/// )
/// ```
/// [locked] 为真时整张卡压淡（仍可点，由调用方给提示）。
class LessonEntryCard extends StatelessWidget {
  const LessonEntryCard({
    super.key,
    required this.subject,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingKey,
    this.lead,
    this.bottom,
    this.onTap,
    this.locked = false,
  });

  /// 科目 id（`math`、`english`、`chinese`、`physics`、`chemistry`），决定强调色。
  final String subject;
  final String title;
  final String? subtitle;

  /// 右侧文字，如星星或「✓」。
  final String? trailing;
  final Key? trailingKey;

  /// 左侧：用 [LessonEntryCard.thumb] 或 [LessonEntryCard.iconBlock] 生成。
  final Widget? lead;

  /// 标题与副标题下方的附加内容（如「学、练、闯」三盏灯）。
  final Widget? bottom;
  final VoidCallback? onTap;
  final bool locked;

  /// 88×52 圆角缩略图（课情景图）。
  static Widget thumb(Widget? child, {Key? key, double width = 88, double height = 52}) =>
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(key: key, width: width, height: height, child: child),
        ),
      );

  /// 48×48 浅色底图标块。
  static Widget iconBlock(String subject, IconData icon) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: LxColors.subjectTint(subject),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: LxColors.subjectColor(subject)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(subject);
    final card = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LxCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              if (lead != null) lead!,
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
                    if (bottom != null) bottom!,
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

/// 单元页排法。宽屏：横幅 →（看故事｜知识卡册）一行 → 课卡两列排满；
/// 手机：横幅 → 课卡单列 → 故事 → 卡册。
///
/// 用法：
/// ```dart
/// UnitPageLayout(
///   listKey: Key('lesson-list-3'),
///   banner: SceneBanner(...), tiles: [LessonEntryCard(...), ...],
///   story: StoryFilmCard(...), album: LessonEntryCard(...),
/// )
/// ```
/// 宽屏第 i 行的 Key 为 `lesson-row-i`。
class UnitPageLayout extends StatelessWidget {
  const UnitPageLayout({
    super.key,
    this.listKey,
    required this.banner,
    required this.tiles,
    this.story,
    this.album,
  });

  final Key? listKey;
  final Widget banner;
  final List<Widget> tiles;

  /// 单元故事片卡；没有传 null。
  final Widget? story;

  /// 知识卡册入口；没有传 null。
  final Widget? album;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= kTemplateWideBreakpoint;
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide
                ? LxContentFrame.maxWidthFor(box.maxWidth)
                : kTemplatePhoneMaxWidth,
          ),
          child: ListView(
            key: listKey,
            padding: const EdgeInsets.all(16),
            children: [
              banner,
              const SizedBox(height: 16),
              if (wide) ...[
                if (story != null || album != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (story != null) Expanded(child: story!),
                      if (story != null && album != null)
                        const SizedBox(width: 16),
                      if (album != null) Expanded(child: album!),
                    ],
                  ),
                for (var i = 0; i < tiles.length; i += 2)
                  Row(
                    key: Key('lesson-row-${i ~/ 2}'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: tiles[i]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: i + 1 < tiles.length
                            ? tiles[i + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ] else ...[
                ...tiles,
                if (story != null) story!,
                if (album != null) album!,
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// 课页（步骤页）版面。宽屏：左（flex 11）本课大图 + 标题与一句话，右（flex 9）步骤卡，
/// 各自滚动；手机：单列 图 → 标题 → 步骤卡。
///
/// 用法：`LessonStepsLayout(art: LessonStepsLayout.art(image), heading: LessonStepsLayout.heading(
/// ordinal: '第 2 课', title: '氧气', goal: '一句话学习目标'), steps: [LessonEntryCard(...)])`。
class LessonStepsLayout extends StatelessWidget {
  const LessonStepsLayout({
    super.key,
    required this.art,
    required this.heading,
    required this.steps,
  });

  final Widget art;
  final Widget heading;
  final List<Widget> steps;

  /// 本课情景图（960:400 整张显示，不裁人物；没有图传 null 用学科渐变色块）。
  static Widget artImage(String subject, Widget? image, {Key? key}) =>
      ClipRRect(
        key: key,
        borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
        child: AspectRatio(
          aspectRatio: 960 / 400,
          child:
              image ??
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LxColors.subjectGradient(subject),
                ),
              ),
        ),
      );

  /// 课序、课名、一句话目标。
  static Widget headingText({
    Key? key,
    Key? ordinalKey,
    required String ordinal,
    required String title,
    String? goal,
  }) => Column(
    key: key,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        ordinal,
        key: ordinalKey,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: LxColors.textSecondary,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        title,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: LxColors.text,
        ),
      ),
      if (goal != null) ...[
        const SizedBox(height: 6),
        Text(
          goal,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
            color: LxColors.textSecondary,
          ),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth >= kTemplateWideBreakpoint) {
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: LxContentFrame.maxWidthFor(box.maxWidth),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 11,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [art, const SizedBox(height: 16), heading],
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(flex: 9, child: ListView(children: steps)),
                ],
              ),
            ),
          ),
        );
      }
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kTemplatePhoneMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              art,
              const SizedBox(height: 12),
              heading,
              const SizedBox(height: 8),
              ...steps,
            ],
          ),
        ),
      );
    },
  );
}
