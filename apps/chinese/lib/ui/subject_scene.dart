// 语文学科页的场景版面部件：单元卡（带场景小图）与右侧进度卡。
// 只接收数据与回调，不含题目逻辑；样式对齐数学学科页（共用 SceneBanner/ProgressRing）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 单元卡：上面场景小图（没图用主题色底），下面一行单元名（放不下自动缩小，不折行）。
/// 未开放显示锁；已选中描主题色边。整卡可点，最小高度 ≥ 64。
class ChineseUnitCard extends StatelessWidget {
  const ChineseUnitCard({
    super.key,
    required this.label,
    required this.onTap,
    this.thumb,
    this.selected = false,
    this.locked = false,
    this.compact = false,
    this.theme,
    this.progress,
  });

  /// 单元主题名（目录数据有才传）；没有就只显示单元名。
  final String? theme;

  /// 进度文字，如「已完成 1 / 3 课」；卡很窄时自动缩成「1/3 课」。
  final String? progress;

  /// 紧凑：进课后顶部单元条用，小图更扁、留白更小，少占首屏。
  final bool compact;

  final String label;
  final Widget? thumb;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor('chinese');
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.white,
        elevation: 0,
        borderRadius: BorderRadius.circular(LxTheme.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(LxTheme.cardRadius),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
              border: Border.all(
                color: selected ? color : const Color(0xFFE3E7F1),
                width: selected ? 2.5 : 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, c) => SizedBox(
                      height:
                          c.maxWidth /
                          (c.maxWidth > 180
                              ? 2.6
                              : (c.maxWidth > 120 ? 2.0 : 1.5)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: locked || thumb == null
                            ? ColoredBox(
                                color: LxColors.subjectTint('chinese'),
                                child: locked
                                    ? const Center(
                                        child: Icon(
                                          Icons.lock_rounded,
                                          key: ValueKey('unit-lock'),
                                          size: 28,
                                          color: LxColors.text,
                                        ),
                                      )
                                    : null,
                              )
                            : thumb,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: locked ? LxColors.textSecondary : LxColors.text,
                      ),
                    ),
                  ),
                  if (theme != null && !compact)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        theme!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: LxColors.textSecondary,
                        ),
                      ),
                    ),
                  if (progress != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          progress!,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: locked
                                ? LxColors.textSecondary
                                : LxColors.subjectColor('chinese'),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 单元条：每行 4 张单元卡（宽屏、手机都一样），卡宽随可用宽度均分，单元名不折行。
class ChineseUnitGrid extends StatelessWidget {
  const ChineseUnitGrid({
    super.key,
    required this.cards,
    this.columns = 4,
    this.compactWideColumns,
  });

  /// 宽度 ≥ 600 时的列数（进课后的紧凑单元条一行排完 8 个）；为空沿用 [columns]。
  final int? compactWideColumns;

  final List<Widget> cards;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.hasBoundedWidth ? c.maxWidth : 600.0;
        final gap = w >= 600 ? 12.0 : 8.0;
        // 手机固定 4 列；宽屏按版心宽自适应（每张卡至少 minCard 宽），行数均衡（8 张：1 行 8 列或 2 行 4 列）。
        final minCard = compactWideColumns != null ? 110.0 : 170.0;
        final maxCols = ((w + gap) / (minCard + gap)).floor().clamp(1, 99);
        final cols = w < 600
            ? columns
            : () {
                final n = cards.isEmpty ? 1 : cards.length;
                final rows = (n / maxCols).ceil();
                return (n / rows).ceil();
              }();
        final cardW = ((w - gap * (cols - 1)) / cols).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards) SizedBox(width: cardW, child: card),
          ],
        );
      },
    );
  }
}

/// 右侧进度卡：进度环（已学课 / 全册课）+ 当前单元各课对勾（只读）+ 成长（经验、等级）。
class ChineseProgressCard extends StatelessWidget {
  const ChineseProgressCard({
    super.key,
    required this.done,
    required this.total,
    required this.unitTitle,
    required this.lessons,
    this.growth,
  });

  final int done;
  final int total;
  final String unitTitle;

  /// 当前单元的课：(课名, 是否已学)。
  final List<({String label, bool learned})> lessons;

  /// 成长面板（GrowthPanel）；没有数据时为空。
  final Widget? growth;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor('chinese');
    return LxCard(
      large: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ProgressRing(
                key: const ValueKey('chinese-ring'),
                done: done,
                total: total,
                size: 88,
                color: color,
                trackColor: LxColors.subjectTint('chinese'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '已完成 $done / $total 课',
                      key: const ValueKey('chinese-ring-label'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '学完一课，进度环就多一段',
                      style: TextStyle(
                        fontSize: 14,
                        color: LxColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (growth != null) ...[const SizedBox(height: 16), growth!],
          if (lessons.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '$unitTitle · ${lessons.length} 课',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: LxColors.text,
              ),
            ),
            const SizedBox(height: 6),
            for (final l in lessons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      l.learned
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: l.learned ? color : LxColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          color: LxColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
