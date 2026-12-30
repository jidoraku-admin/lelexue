/// 场景版面组件（共用，五科换图换数据即可）：
/// SceneBanner 场景横幅、TwoColumnLayout 双栏、StageCard 场景舞台、
/// ProgressRing 进度环、GrowthCard 成长卡。
/// 全部参数化：颜色、背景图、文字、数据都由调用方传入，组件内不含学科或真实数据。
library scene_layout;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';
import 'mascot.dart';

/// 场景横幅。背景：[background]（图或任意 Widget，可空）叠在 [colors] 渐变上；
/// 为空时只有主题色渐变 + [character]，不留占位标记。
///
/// 宽（≥[wideBreakpoint]）：左角色、右文字（标题/副标题/[child]/[action]）。
/// 窄：角色缩小与标题同行，[child] 与 [action] 排在下面。角色与文字并排，互不遮挡。
class SceneBanner extends StatelessWidget {
  const SceneBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.colors = const [Color(0xFFFFE9D6), Color(0xFFFFD3A8)],
    this.background,
    this.character,
    this.characterSize = 200,
    this.child,
    this.action,
    this.titleColor = LxColors.text,
    this.subtitleColor = LxColors.textSecondary,
    this.wideBreakpoint = 640,
    this.titleKey,
    this.minHeight = 0,
    this.textBackdrop,
  });

  final String title;
  final String? subtitle;

  /// 主题渐变色（至少 2 个）。
  final List<Color> colors;

  /// 背景图或场景；null 则只用渐变。
  final Widget? background;

  /// 角色（如 Mascot）；null 则不留位置。
  final Widget? character;

  /// 宽屏角色占位边长；窄屏取其 0.4 倍（不小于 64）。
  final double characterSize;

  /// 标题下的内容槽（如今日任务卡）。
  final Widget? child;

  /// 主按钮槽；有 [child] 时通常把按钮放在 child 里，此槽用于没有 child 的场景。
  final Widget? action;
  final Color titleColor;
  final Color subtitleColor;
  final double wideBreakpoint;
  final Key? titleKey;

  /// 最小高度（宽屏与右侧卡等高用）；内容矮时垂直居中。
  final double minHeight;

  /// 标题文字区的半透明底衬色（如白色 0.78 透明度）；null 不加。背景是图片时用来保证文字对比度。
  final Color? textBackdrop;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors.length >= 2 ? colors : [colors.first, colors.first],
          ),
        ),
        child: Stack(
          // 外层给了定高（两栏同高）时，内容区拿到同样的定高并垂直居中。
          fit: StackFit.passthrough,
          children: [
            if (background != null)
              Positioned.fill(child: ExcludeSemantics(child: background!)),
            LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= wideBreakpoint;
              return ConstrainedBox(
                constraints: BoxConstraints(
                    minHeight: wide ? minHeight : 0, minWidth: c.maxWidth),
                child: Center(child: wide ? _wide() : _narrow()),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _texts({required double titleSize, required double subSize}) {
    final col = _textsColumn(titleSize: titleSize, subSize: subSize);
    if (textBackdrop == null) return col;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: textBackdrop,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: col,
      ),
    );
  }

  Widget _textsColumn({required double titleSize, required double subSize}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              key: titleKey,
              style: TextStyle(
                  fontSize: titleSize,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: titleColor)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: TextStyle(
                    fontSize: subSize, height: 1.3, color: subtitleColor)),
          ],
        ],
      );

  Widget _wide() => Padding(
        padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (character != null) ...[
              SizedBox(
                  width: characterSize,
                  height: characterSize,
                  child: FittedBox(child: character)),
              const SizedBox(width: 24),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _texts(titleSize: 32, subSize: 18),
                  if (child != null) ...[const SizedBox(height: 20), child!],
                  if (action != null) ...[const SizedBox(height: 16), action!],
                ],
              ),
            ),
          ],
        ),
      );

  Widget _narrow() {
    final cs = (characterSize * 0.4).clamp(64.0, 96.0);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (character != null) ...[
                SizedBox(
                    width: cs, height: cs, child: FittedBox(child: character)),
                const SizedBox(width: 12),
              ],
              Expanded(child: _texts(titleSize: 20, subSize: 14)),
            ],
          ),
          if (child != null) ...[const SizedBox(height: 14), child!],
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// 双栏：≥[breakpoint] 左主右辅（[mainFlex]:[sideFlex]，默认 7:5）；
/// 窄屏单栏，默认把右栏排到上方（[sideOnTopWhenNarrow]），首页等以主栏为重点的页面可传 false。
class TwoColumnLayout extends StatelessWidget {
  const TwoColumnLayout({
    super.key,
    required this.main,
    required this.side,
    this.breakpoint = 1000,
    this.mainFlex = 7,
    this.sideFlex = 5,
    this.gap = 24,
    this.sideOnTopWhenNarrow = true,
    this.equalHeight = false,
  });

  /// 宽屏两栏同高：两栏都撑到较高的那一栏的高度（底边对齐）。
  final bool equalHeight;

  final Widget main;
  final Widget side;
  final double breakpoint;
  final int mainFlex;
  final int sideFlex;
  final double gap;
  final bool sideOnTopWhenNarrow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final width =
          c.hasBoundedWidth ? c.maxWidth : MediaQuery.sizeOf(context).width;
      if (width >= breakpoint) {
        // 不用 IntrinsicHeight（子组件含 LayoutBuilder 时不支持）；
        // 想两栏等高：[equalHeight]（自定义布局，两栏撑到较高者），或给两侧传同一个 minHeight。
        if (equalHeight) {
          return _EqualHeightRow(
            mainFlex: mainFlex,
            sideFlex: sideFlex,
            gap: gap,
            children: [main, side],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: mainFlex, child: main),
            SizedBox(width: gap),
            Expanded(flex: sideFlex, child: side),
          ],
        );
      }
      final a = sideOnTopWhenNarrow ? side : main;
      final b = sideOnTopWhenNarrow ? main : side;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [a, SizedBox(height: gap / 2), b],
      );
    });
  }
}

/// 两栏同高的行：先按宽度量出两栏，再把较矮的一栏撑到较高者的高度。
/// 不用 IntrinsicHeight（子组件含 LayoutBuilder 时不支持）。
class _EqualHeightRow extends MultiChildRenderObjectWidget {
  const _EqualHeightRow({
    required this.mainFlex,
    required this.sideFlex,
    required this.gap,
    required super.children,
  });

  final int mainFlex;
  final int sideFlex;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualHeightRow(mainFlex, sideFlex, gap);

  @override
  void updateRenderObject(
      BuildContext context, _RenderEqualHeightRow renderObject) {
    renderObject
      ..mainFlex = mainFlex
      ..sideFlex = sideFlex
      ..gap = gap;
  }
}

class _EqualHeightParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualHeightParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualHeightParentData> {
  _RenderEqualHeightRow(this._mainFlex, this._sideFlex, this._gap);

  int _mainFlex;
  int _sideFlex;
  double _gap;

  set mainFlex(int v) {
    if (v == _mainFlex) return;
    _mainFlex = v;
    markNeedsLayout();
  }

  set sideFlex(int v) {
    if (v == _sideFlex) return;
    _sideFlex = v;
    markNeedsLayout();
  }

  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualHeightParentData) {
      child.parentData = _EqualHeightParentData();
    }
  }

  @override
  void performLayout() {
    final main = firstChild!;
    final side = childAfter(main)!;
    final avail = constraints.maxWidth - _gap;
    final mainW = avail * _mainFlex / (_mainFlex + _sideFlex);
    final sideW = avail - mainW;
    main.layout(BoxConstraints(minWidth: mainW, maxWidth: mainW),
        parentUsesSize: true);
    side.layout(BoxConstraints(minWidth: sideW, maxWidth: sideW),
        parentUsesSize: true);
    final h = main.size.height > side.size.height
        ? main.size.height
        : side.size.height;
    if (main.size.height != h) {
      main.layout(BoxConstraints.tightFor(width: mainW, height: h),
          parentUsesSize: true);
    }
    if (side.size.height != h) {
      side.layout(BoxConstraints.tightFor(width: sideW, height: h),
          parentUsesSize: true);
    }
    (main.parentData! as _EqualHeightParentData).offset = Offset.zero;
    (side.parentData! as _EqualHeightParentData).offset =
        Offset(mainW + _gap, 0);
    size = constraints.constrain(Size(constraints.maxWidth, h));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// 场景舞台：上半场景（[scene]，可带情景气泡 [bubble]），下半内容区 [child] 放大占满。
/// 高度有界时按 [sceneFlex]:[contentFlex] 分配；无界时场景取 [sceneHeight]，内容自适应。
class StageCard extends StatelessWidget {
  const StageCard({
    super.key,
    required this.child,
    this.scene,
    this.bubble,
    this.colors = const [Color(0xFFDFF1FF), Color(0xFFBFE3FF)],
    this.sceneFlex = 2,
    this.contentFlex = 3,
    this.sceneHeight = 180,
    this.contentPadding = const EdgeInsets.all(20),
    this.bubbleBeside = false,
    this.characterSize = 96,
    this.characterAbove = false,
    this.sceneAction,
    this.bubbleFontSize = 18,
    this.bubbleKey,
  });

  /// 气泡文字的 Key（可空；各科测试按它取题干文字）。
  final Key? bubbleKey;

  /// 气泡文字字号（矮屏可收到 16，不小于 14）。
  final double bubbleFontSize;

  /// true（与 [bubbleBeside] 一起用）：窄屏矮屏用——小头像排在气泡上方（一行，右侧可放 [sceneAction]），
  /// 气泡占满整行宽度，文字不再被头像挤成窄窄一列。
  final bool characterAbove;

  /// [characterAbove] 时头像同一行右侧的小按钮（如朗读）。
  final Widget? sceneAction;

  /// true：气泡与 [scene]（角色）并排排在场景里（角色在左、气泡在右，场景高度随文字自适应），
  /// 气泡不再浮在场景上方盖住角色或背景；false：气泡浮在场景顶部居中。
  final bool bubbleBeside;

  /// [bubbleBeside] 时角色槽的边长。
  final double characterSize;

  /// 下半内容区。
  final Widget child;

  /// 上半场景（角色、插画等）；null 则只有渐变。
  final Widget? scene;

  /// 情景气泡文字（如「3 支笔和 2 本本子」）。
  final String? bubble;
  final List<Color> colors;
  final int sceneFlex;
  final int contentFlex;
  final double sceneHeight;
  final EdgeInsetsGeometry contentPadding;

  Widget _bubbleBox() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(bubble!,
            key: bubbleKey,
            style: TextStyle(
                fontSize: bubbleFontSize,
                height: 1.45,
                fontWeight: FontWeight.w700,
                color: LxColors.text)),
      );

  Widget _sceneAbove() => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors.length >= 2 ? colors : [colors.first, colors.first],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (scene != null)
                    SizedBox(
                        width: characterSize,
                        height: characterSize,
                        child: ExcludeSemantics(child: scene!)),
                  const Spacer(),
                  if (sceneAction != null) sceneAction!,
                ],
              ),
              const SizedBox(height: 4),
              _bubbleBox(),
            ],
          ),
        ),
      );

  Widget _sceneBeside() => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors.length >= 2 ? colors : [colors.first, colors.first],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (scene != null) ...[
                SizedBox(
                    width: characterSize,
                    height: characterSize,
                    child: ExcludeSemantics(child: scene!)),
                const SizedBox(width: 12),
              ],
              Expanded(child: _bubbleBox()),
            ],
          ),
        ),
      );

  Widget _scene() => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors.length >= 2 ? colors : [colors.first, colors.first],
          ),
        ),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            if (scene != null)
              Positioned.fill(child: ExcludeSemantics(child: scene!)),
            if (bubble != null)
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(bubble!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: LxColors.text)),
                  ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
      child: DecoratedBox(
        decoration: const BoxDecoration(color: Colors.white),
        child: LayoutBuilder(builder: (context, c) {
          final bounded = c.hasBoundedHeight;
          return Column(
            mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (bubbleBeside && bubble != null)
                (characterAbove ? _sceneAbove() : _sceneBeside())
              else if (bounded)
                Expanded(flex: sceneFlex, child: _scene())
              else
                SizedBox(height: sceneHeight, child: _scene()),
              if (bounded)
                Expanded(
                    flex: contentFlex,
                    child: Padding(padding: contentPadding, child: child))
              else
                Padding(padding: contentPadding, child: child),
            ],
          );
        }),
      ),
    );
  }
}

/// 进度环：中间文字「done/total」，字号随环缩放并限制在环内圈，不压环。
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 72,
    this.color = LxColors.brandStart,
    this.trackColor = const Color(0xFFFFE3CC),
    this.textColor = LxColors.text,
    this.label,
    this.semanticLabel,
  });

  final int done;
  final int total;
  final double size;
  final Color color;
  final Color trackColor;
  final Color textColor;

  /// 中间文字；缺省「done/total」。
  final String? label;

  /// 读屏文字；缺省「进度 done / total」。
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final stroke = (size * 0.11).clamp(4.0, 10.0);
    final inner = size - stroke * 2 - size * 0.12;
    final text = label ?? '$done/$total';
    return Semantics(
      label: semanticLabel ?? '进度 $done / $total',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: ratio,
                strokeWidth: stroke,
                backgroundColor: trackColor,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            ExcludeSemantics(
              child: SizedBox(
                width: inner,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(text,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: size * 0.26,
                          fontWeight: FontWeight.w800,
                          color: textColor)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 成长卡里「最近学的」一条：科目·课名，点了进入那一课。
class GrowthRecentItem {
  const GrowthRecentItem({
    required this.label,
    required this.onTap,
    this.subject,
  });

  /// 如「数学 · 只有加减或只有乘除」。
  final String label;
  final VoidCallback onTap;

  /// 科目 wireName，用来给小圆点上科目色；可空。
  final String? subject;
}

/// 成长卡：星星、已学课数、已掌握知识点三项。数据由调用方传入；
/// [stars]、[learnedLessons]、[masteredPoints] 全为 null 或 0 时显示空状态。
class GrowthCard extends StatelessWidget {
  const GrowthCard({
    super.key,
    this.stars,
    this.learnedLessons,
    this.masteredPoints,
    this.title = '我的成长',
    this.starsLabel = '星星',
    this.lessonsLabel = '已完成',
    this.masteredLabel,
    this.emptyTitle = '完成第一课，这里就会亮起来',
    this.emptyHint = '学完一课，星星和知识点会在这里记下来',
    this.emptyIllustration,
    this.accent = LxColors.brandStart,
    this.trailing,
    this.onTap,
    this.minHeight = 0,
    this.compact = false,
    this.recent = const [],
    this.recentTitle = '最近学的',
    this.reviewDue,
  });

  /// 最近学的两三条（有记录时在三项数字下面显示）；空则不显示这一块。
  final List<GrowthRecentItem> recent;
  final String recentTitle;

  /// 今天该复习的个数；null 或 0 不显示这一行（没有数据不造数）。
  final int? reviewDue;

  final int? stars;
  final int? learnedLessons;
  final int? masteredPoints;
  final String title;
  final String starsLabel;
  final String lessonsLabel;
  /// 缺省：窄屏紧凑版「已掌握」（一行放得下），宽屏「已掌握知识点」。
  final String? masteredLabel;
  final String emptyTitle;
  final String emptyHint;

  /// 空状态插画；缺省用乐乐「开心」。
  final Widget? emptyIllustration;
  final Color accent;

  /// 标题右侧小字等。
  final Widget? trailing;
  final VoidCallback? onTap;

  /// 最小高度（宽屏与左侧横幅等高用）。
  final double minHeight;

  /// 窄屏紧凑版：空状态时插画与文字同一行，少占首屏。
  final bool compact;

  bool get isEmpty =>
      (stars ?? 0) <= 0 &&
      (learnedLessons ?? 0) <= 0 &&
      (masteredPoints ?? 0) <= 0;

  Widget _tile(int value, String label, Color tint) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$value',
                    style: TextStyle(
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color:
                            Color.alphaBlend(const Color(0x66000000), tint))),
              ),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                      fontSize: 14, color: LxColors.textSecondary)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final head = Row(
      children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: LxColors.text)),
        ),
        if (trailing != null) trailing!,
      ],
    );
    final emptyTexts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(emptyTitle,
            key: const Key('growth-card-empty'),
            textAlign: compact ? TextAlign.start : TextAlign.center,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: LxColors.text)),
        const SizedBox(height: 4),
        Text(emptyHint,
            textAlign: compact ? TextAlign.start : TextAlign.center,
            style:
                const TextStyle(fontSize: 14, color: LxColors.textSecondary)),
      ],
    );
    final body = isEmpty
        ? (compact
            ? Row(
                children: [
                  emptyIllustration ?? const Mascot(MascotPose.happy, size: 64),
                  const SizedBox(width: 12),
                  Expanded(child: emptyTexts),
                ],
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    emptyIllustration ??
                        const Mascot(MascotPose.happy, size: 96),
                    const SizedBox(height: 10),
                    emptyTexts,
                  ],
                ),
              ))
        : IntrinsicHeight(
            child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tile(stars ?? 0, starsLabel, const Color(0xFFE0A100)),
              const SizedBox(width: 10),
              _tile(learnedLessons ?? 0, lessonsLabel, accent),
              const SizedBox(width: 10),
              _tile(masteredPoints ?? 0,
                  masteredLabel ?? (compact ? '已掌握' : '已掌握知识点'),
                  const Color(0xFF157A3C)),
            ],
          ));
    final due = reviewDue ?? 0;
    final extras = <Widget>[
      if (!isEmpty && recent.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(recentTitle,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: LxColors.textSecondary)),
        const SizedBox(height: 4),
        for (final r in recent)
          InkWell(
            key: Key('growth-recent-${recent.indexOf(r)}'),
            borderRadius: BorderRadius.circular(10),
            onTap: r.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: r.subject == null
                          ? accent
                          : LxColors.subjectColor(r.subject!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: LxColors.text)),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      size: 20, color: LxColors.textSecondary),
                ],
              ),
            ),
          ),
      ],
      if (!isEmpty && due > 0) ...[
        const SizedBox(height: 8),
        Row(
          key: const Key('growth-review-due'),
          children: [
            const Icon(Icons.replay_rounded,
                size: 18, color: LxColors.textSecondary),
            const SizedBox(width: 8),
            Text('今天该复习 $due 个',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LxColors.text)),
          ],
        ),
      ],
    ];
    return LxCard(
      large: true,
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
          constraints:
              BoxConstraints(minHeight: (minHeight - 40).clamp(0, 9999)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            // 有记录时内容从顶部排起；空状态才垂直居中。
            mainAxisAlignment:
                isEmpty ? MainAxisAlignment.center : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              const SizedBox(height: 14),
              if (isEmpty) Center(child: body) else body,
              ...extras,
            ],
          )),
    );
  }
}
