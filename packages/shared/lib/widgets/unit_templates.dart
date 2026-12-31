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
/// LessonCard(
///   subject: 'chemistry',
///   lead: LessonCard.thumb(SceneAssets.lesson('chemistry', 1, 2)!),
///   title: '第 2 课 氧气', subtitle: '本课学习目标一句话',
///   trailing: '★★', onTap: open,
/// )
/// ```
/// [locked] 为真时整张卡压淡（仍可点，由调用方给提示）。
class LessonCard extends StatelessWidget {
  const LessonCard({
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
    this.titleMaxLines,
  });

  /// 标题最多几行；null＝不限（默认，与以前一致）。设了就超出省略。
  final int? titleMaxLines;

  /// 科目 id（`math`、`english`、`chinese`、`physics`、`chemistry`），决定强调色。
  final String subject;
  final String title;
  final String? subtitle;

  /// 右侧文字，如星星或「✓」。
  final String? trailing;
  final Key? trailingKey;

  /// 左侧：用 [LessonCard.thumb] 或 [LessonCard.iconBlock] 生成。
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
                      maxLines: titleMaxLines,
                      overflow: titleMaxLines == null
                          ? null
                          : TextOverflow.ellipsis,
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

/// 课卡下方的「学、练、闯」三盏灯：亮＝已完成。图标加文字区分，不只靠颜色，不闪烁。
///
/// - [onLampTap]：点某盏灯的回调（0 学、1 练、2 闯，[on] 为该灯是否亮）。
/// - [lampHints]：三条说明（长度 3，null 项＝不提示）；点「没亮」的灯时用底部提示条显示。
///   两者可同时用。都不传时灯不可点，外观与以前一致。
/// 手机 360 宽时整排缩放到一行放下（不换行、不溢出）。
class LessonLampRow extends StatelessWidget {
  const LessonLampRow({
    super.key,
    required this.learned,
    required this.practiced,
    required this.challenged,
    this.onLampTap,
    this.lampHints,
    this.names = const ['学', '练', '闯'],
  });

  final bool learned;
  final bool practiced;
  final bool challenged;
  final void Function(int index, bool on)? onLampTap;
  final List<String?>? lampHints;
  final List<String> names;

  bool get _tappable => onLampTap != null || lampHints != null;

  @override
  Widget build(BuildContext context) {
    final ons = [learned, practiced, challenged];
    Widget lamp(int i) {
      final on = ons[i];
      final name = names[i];
      final child = Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.lightbulb : Icons.lightbulb_outline,
              size: 18,
              color: on ? LxColors.sun : LxColors.starOff,
              key: Key('lamp-$name-${on ? 'on' : 'off'}'),
            ),
            const SizedBox(width: 2),
            Text(
              name,
              style: const TextStyle(
                fontSize: 14,
                color: LxColors.textSecondary,
              ),
            ),
          ],
        ),
      );
      if (!_tappable) return child;
      return InkWell(
        key: Key('lamp-tap-$i'),
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          onLampTap?.call(i, on);
          final hint = (lampHints != null && i < lampHints!.length)
              ? lampHints![i]
              : null;
          if (!on && hint != null) {
            ScaffoldMessenger.maybeOf(context)
              ?..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(hint)));
          }
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Center(widthFactor: 1, child: child),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [lamp(0), lamp(1), lamp(2)],
        ),
      ),
    );
  }
}

/// 单元页排法。宽屏：横幅 →（看故事｜知识卡册）一行 → 课卡两列排满；
/// 手机：横幅 → 课卡单列 → 故事 → 卡册。
///
/// 用法：
/// ```dart
/// UnitPageLayout(
///   listKey: Key('lesson-list-3'),
///   banner: SceneBanner(...), tiles: [LessonCard(...), ...],
///   story: StoryFilmCard(...), album: LessonCard(...),
/// )
/// ```
/// 宽屏第 i 行的 Key 为 `lesson-row-i`。
class UnitPageLayout extends StatelessWidget {
  const UnitPageLayout({
    super.key,
    this.listKey,
    required this.banner,
    this.tiles = const [],
    this.story,
    this.album,
    this.entryLabel,
    this.footer,
    this.sections = const [],
  });

  final Key? listKey;
  final Widget banner;

  /// 课卡；与 [sections] 可同时用（先画 [tiles]，再画各分组）。
  final List<Widget> tiles;

  /// 单元故事片卡；没有传 null。
  final Widget? story;

  /// 知识卡册入口；没有传 null。
  final Widget? album;

  /// 课卡列表上方的入口小标签（如「本单元的课」）；null 不显示。Key 为 `unit-entry-label`。
  final String? entryLabel;

  /// 页面最底部的插槽（如「期中考试」入口、提示文字）；null 不显示。
  final Widget? footer;

  /// 分组：科目页要在一页里列出多个单元时，每个单元一组（小标题＋课卡），
  /// 各组内部排法与 [tiles] 相同。宽屏分组行 Key 为 `lesson-row-s{组}-{行}`。
  final List<UnitPageSection> sections;

  Widget _label(String text, {Key? key}) => Padding(
    key: key,
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: LxColors.textSecondary,
      ),
    ),
  );

  List<Widget> _tileRows(List<Widget> list, bool wide, String keyPrefix) {
    if (!wide) return list;
    return [
      for (var i = 0; i < list.length; i += 2)
        Row(
          key: Key('$keyPrefix${i ~/ 2}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: list[i]),
            const SizedBox(width: 16),
            Expanded(
              child: i + 1 < list.length ? list[i + 1] : const SizedBox.shrink(),
            ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= kTemplateWideBreakpoint;
      final storyAlbum = (story != null || album != null)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (story != null) Expanded(child: story!),
                if (story != null && album != null) const SizedBox(width: 16),
                if (album != null) Expanded(child: album!),
              ],
            )
          : null;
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
              if (wide && storyAlbum != null) storyAlbum,
              if (entryLabel != null)
                _label(entryLabel!, key: const Key('unit-entry-label')),
              ..._tileRows(tiles, wide, 'lesson-row-'),
              for (var g = 0; g < sections.length; g++) ...[
                if (sections[g].label != null)
                  _label(sections[g].label!, key: Key('unit-section-$g')),
                ..._tileRows(sections[g].tiles, wide, 'lesson-row-s$g-'),
              ],
              if (!wide) ...[
                if (story != null) story!,
                if (album != null) album!,
              ],
              if (footer != null) ...[const SizedBox(height: 8), footer!],
            ],
          ),
        ),
      );
    },
  );
}

/// [UnitPageLayout.sections] 的一组：小标题（可空）＋这一组的课卡。
class UnitPageSection {
  const UnitPageSection({this.label, required this.tiles});

  final String? label;
  final List<Widget> tiles;
}

/// 课页（步骤页）版面。宽屏：左（flex 11）本课大图 + 标题与一句话，右（flex 9）步骤卡，
/// 各自滚动；手机：单列 图 → 标题 → 步骤卡。
///
/// 用法：`LessonStepsLayout(art: LessonStepsLayout.art(image), heading: LessonStepsLayout.heading(
/// ordinal: '第 2 课', title: '氧气', goal: '一句话学习目标'), steps: [LessonCard(...)])`。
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
    Key? titleKey,
    Key? goalKey,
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
        key: titleKey,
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
          key: goalKey,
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
        // 电脑版：文字和卡片放大一档（×1.2），内容整体在屏内垂直居中，下半屏不空着。
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * 1.2),
          ),
          child: Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: LxContentFrame.maxWidthFor(box.maxWidth),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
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
                    Expanded(
                      flex: 9,
                      child: ListView(
                        shrinkWrap: true,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
                        children: [
                          for (final s in steps) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: s,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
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
            // 步骤卡只有几张：全部建好，读屏与自动化测试都能直接找到屏外的按钮。
            scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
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
