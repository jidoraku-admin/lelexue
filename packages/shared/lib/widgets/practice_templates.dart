/// 五科共用的「练习答题页」版面模板（数学新版抽出）。
///
/// 只管样式：不含判题、进度记录、题库读取，也不含学科文案；调用方传入题干、选项、
/// 反馈卡和各种回调。宽屏（≥900）左边题卡 + 反馈卡、右栏「本课进度」「本题考的知识点」；
/// 手机单列，选项高度 ≥ 48，反馈固定在下方同屏可见。
library practice_templates;

import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';
import 'scene_layout.dart' show ProgressRing;
import 'unit_templates.dart';

/// 宽屏判定：屏宽 ≥ 900 用左右两栏。
bool practiceIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;

/// 题卡顶部的淡色场景横幅：场景图压到很淡，向导和开场白放在上面。
class PracticeSceneStrip extends StatelessWidget {
  const PracticeSceneStrip({
    super.key,
    required this.subject,
    required this.image,
    required this.guide,
    required this.opening,
    this.height = 72,
  });

  /// 科目 id，决定底色。
  final String subject;

  /// 本课场景图（会被压淡）；没有传 null。
  final Widget? image;
  final Widget guide;
  final Widget opening;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(subject);
    return ClipRRect(
      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
      child: Container(
        key: const Key('practice-scene-strip'),
        height: height,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null) Opacity(opacity: 0.28, child: image),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: height - 8,
                    height: height - 8,
                    child: FittedBox(child: guide),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: opening),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 右栏小卡：标题 + 内容。
class PracticeSideCard extends StatelessWidget {
  const PracticeSideCard({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => LxCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

/// 「本课进度」：圆环 + 已做/还剩。
class PracticeProgressBody extends StatelessWidget {
  const PracticeProgressBody({
    super.key,
    required this.subject,
    required this.done,
    required this.total,
    this.streak,
    this.retryNo = 0,
    this.titleKey,
    this.titleText,
  });
  final String subject;
  final int done;
  final int total;
  final Widget? streak;

  /// 「第 i / N 题」那一行的 Key（测试与读屏定位用）。
  final Key? titleKey;

  /// 非 null 时用它代替默认的「第 i / N 题」「再练 k 题」（如多局时加「（第 2 / 4 局）」）。
  final String? titleText;

  /// 大于 0＝正在做补的第几道「再练」题；题号与环仍按本组 [total] 题不变。
  final int retryNo;

  @override
  Widget build(BuildContext context) {
    final left = (total - done).clamp(0, total);
    return Row(
      children: [
        ProgressRing(
          done: done,
          total: total,
          size: 76,
          color: LxColors.subjectColor(subject),
          trackColor: LxColors.tileEdge,
          semanticLabel: '已做 $done 题，共 $total 题',
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titleText ??
                    (retryNo > 0
                        ? '再练 $retryNo 题'
                        : '第 ${(done + 1).clamp(1, total)} / $total 题'),
                key: titleKey,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: LxColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                retryNo > 0
                    ? '本组 $total 题已做完，再巩固一下'
                    : (left > 1 ? '还剩 ${left - 1} 题' : '最后一题啦'),
                style: const TextStyle(
                  fontSize: 14,
                  color: LxColors.textSecondary,
                ),
              ),
              if (streak != null) streak!,
            ],
          ),
        ),
      ],
    );
  }
}

/// 「本题考的知识点」：本课名 + 学习目标。
class PracticeKnowledgeBody extends StatelessWidget {
  const PracticeKnowledgeBody({
    super.key,
    required this.unitTitle,
    this.lessonName,
    this.goal,
  });
  final String unitTitle;
  final String? lessonName;
  final String? goal;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        lessonName == null ? unitTitle : '$unitTitle · $lessonName',
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: LxColors.text,
        ),
      ),
      if (goal != null) ...[
        const SizedBox(height: 4),
        Text(
          goal!,
          style: const TextStyle(fontSize: 14, color: LxColors.textSecondary),
        ),
      ],
    ],
  );
}

/// 进练习前的概念动画页（新版）：本课场景图铺底（压淡），一句话放在白色圆角卡里，
/// 右上角「跳过」一进来就能点。不再用深色底和方块。
class PracticeConceptFrame extends StatelessWidget {
  const PracticeConceptFrame({
    super.key,
    required this.frameKey,
    required this.canvasKey,
    required this.skipKey,
    required this.captionKey,
    required this.subject,
    required this.image,
    required this.animation,
    required this.caption,
    required this.shots,
    required this.reduce,
    required this.onSkip,
  });

  final Key frameKey;
  final Key canvasKey;
  final Key skipKey;
  final Key captionKey;
  final String subject;

  /// 本课场景图；没有传 null。
  final Widget? image;
  final Animation<double> animation;
  final String Function(int shot) caption;
  final int shots;
  final bool reduce;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: frameKey,
      color: LxColors.background,
      child: Stack(
        children: [
          Positioned.fill(
            child: KeyedSubtree(
              key: canvasKey,
              child: Padding(
                // 字幕放在画面下方的留白里，不压住图上的人物。
                padding: const EdgeInsets.fromLTRB(12, 56, 12, 112),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                  child: ColoredBox(
                    color: LxColors.subjectColor(subject)
                        .withValues(alpha: 0.10),
                    child: image ?? const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 16,
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final shot = (animation.value * shots).floor().clamp(
                  0,
                  shots - 1,
                );
                return Center(
                  child: Container(
                    key: captionKey,
                    constraints: const BoxConstraints(maxWidth: 640),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                    ),
                    child: Text(
                      caption(shot),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 4,
            right: 8,
            child: LxButton.secondary(
              key: skipKey,
              label: '跳过',
              expand: false,
              onPressed: onSkip,
            ),
          ),
        ],
      ),
    );
  }
}

/// 选项的显示状态：正常、选错（✗）、正确答案（✓）。
enum PracticeOptionState { normal, wrong, correct }

/// 答题选项：白底描边，按下有反应；选错标 ✗（红），正确答案标 ✓（绿）。宽屏更大，手机高度 ≥ 56。
class PracticeOption extends StatefulWidget {
  const PracticeOption({
    super.key,
    required this.subject,
    required this.label,
    required this.onTap,
    this.state = PracticeOptionState.normal,
    this.big = false,
    this.compact = false,
  });
  final String subject;
  final String label;
  final VoidCallback? onTap;
  final PracticeOptionState state;
  final bool big;

  /// 手机上答完出反馈时压到最小可点高度 48。
  final bool compact;

  @override
  State<PracticeOption> createState() => _PracticeOptionState();
}

class _PracticeOptionState extends State<PracticeOption> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor(widget.subject);
    final st = widget.state;
    final border = switch (st) {
      PracticeOptionState.wrong => const Color(0xFFD64545),
      PracticeOptionState.correct => LxColors.correct,
      _ => _down ? color : color.withValues(alpha: 0.55),
    };
    final bg = switch (st) {
      PracticeOptionState.wrong => const Color(0xFFFFEDED),
      PracticeOptionState.correct => LxColors.correctBg,
      _ => _down ? color.withValues(alpha: 0.12) : Colors.white,
    };
    final mark = switch (st) {
      PracticeOptionState.wrong => '✗',
      PracticeOptionState.correct => '✓',
      _ => null,
    };
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.98 : 1,
          duration: const Duration(milliseconds: 80),
          child: Container(
            constraints: BoxConstraints(
              minHeight: widget.big ? 72 : (widget.compact ? 48 : 56),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: widget.compact ? 6 : 10,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
              border: Border.all(color: border, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: widget.big ? 24 : 18,
                      fontWeight: FontWeight.w800,
                      color: LxColors.text,
                    ),
                  ),
                ),
                if (mark != null)
                  Text(
                    mark,
                    style: TextStyle(
                      fontSize: widget.big ? 26 : 20,
                      fontWeight: FontWeight.w900,
                      color: st == PracticeOptionState.wrong
                          ? const Color(0xFFD64545)
                          : LxColors.correct,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// 选项区：窄屏单列，宽屏（≥600）两列；落单的最后一项居中。
class PracticeOptionGrid extends StatelessWidget {
  const PracticeOptionGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final two = c.maxWidth >= 600;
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

/// 题卡：一张白卡里放「先到这里」小字（右上）、场景横幅 [strip]、垂直居中的题干 [stem] 和选项 [options]。
///
/// [wide] 宽屏放大内边距；[tight] 手机答完出反馈时压缩；[minHeight] 宽屏无反馈时撑满一屏的最小高度。
/// 用法：`PracticeQuestionCard(wide: w, tight: t, onPause: pause, strip: PracticeSceneStrip(...),
/// stem: Text(题干), options: PracticeOptionGrid(children: [PracticeOption(...)]))`。
class PracticeQuestionCard extends StatelessWidget {
  const PracticeQuestionCard({
    super.key,
    required this.wide,
    this.tight = false,
    this.minHeight = 0,
    this.onPause,
    this.pauseKey = const Key('practice-pause'),
    this.pauseLabel = '先到这里',
    this.strip,
    required this.stem,
    required this.options,
  });

  final bool wide;
  final bool tight;
  final double minHeight;
  final VoidCallback? onPause;
  final Key pauseKey;
  final String pauseLabel;
  final Widget? strip;

  /// 题干（可含图）。
  final Widget stem;

  /// 选项区或填空输入。
  final Widget options;

  @override
  Widget build(BuildContext context) => LxCard(
    padding: EdgeInsets.all(wide ? 24 : 14),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!tight && onPause != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: pauseKey,
              onPressed: onPause,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: LxColors.textSecondary,
                textStyle: const TextStyle(fontSize: 13),
              ),
              child: Text(pauseLabel),
            ),
          ),
        if (strip != null) strip!,
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (minHeight - 150).clamp(0.0, 4000.0),
          ),
          child: Align(
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: wide ? 16 : (tight ? 6 : 12)),
                stem,
                SizedBox(height: wide ? 28 : (tight ? 8 : 16)),
                options,
                SizedBox(height: wide ? 16 : (tight ? 0 : 8)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// 答题页整体排法：宽屏左边 [card]（反馈卡紧跟其下、同宽同圆角，一起滚）+ 右栏 [sideCards]；
/// 手机单列，[narrowInfo] 在题卡上方，反馈固定在题卡下方。
///
/// [card] 收到「宽屏无反馈时撑满一屏所需的最小高度」，传给 [PracticeQuestionCard.minHeight]。
class PracticeCardLayout extends StatefulWidget {
  const PracticeCardLayout({
    super.key,
    required this.card,
    this.feedback,
    this.narrowInfo,
    this.sideCards = const [],
    this.tight = false,
    this.tightTop,
  });

  final Widget Function(double minHeight) card;
  final Widget? feedback;

  /// 手机（非 tight）时题卡上方的一行进度小字。
  final Widget? narrowInfo;

  /// 宽屏右栏的卡片（通常是两张 [PracticeSideCard]）。
  final List<Widget> sideCards;

  /// 手机答完出反馈、题卡收紧。
  final bool tight;

  /// tight 时放在题卡上面的小字（如连击）。
  final Widget? tightTop;

  @override
  State<PracticeCardLayout> createState() => _PracticeCardLayoutState();
}

class _PracticeCardLayoutState extends State<PracticeCardLayout> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PracticeCardLayout old) {
    super.didUpdateWidget(old);
    // 反馈刚出现：滚到底，让选项（✗/✓）与整张反馈卡（含「我知道了」）都在可视范围内。
    if (old.feedback == null && widget.feedback != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final feedback = widget.feedback;
    final narrowInfo = widget.narrowInfo;
    final sideCards = widget.sideCards;
    final tight = widget.tight;
    final tightTop = widget.tightTop;
    final wide = practiceIsWide(context);
    final main = Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              controller: _scroll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (tight && tightTop != null) tightTop,
                  if (!wide && !tight && narrowInfo != null) ...[
                    narrowInfo,
                    const SizedBox(height: 8),
                  ],
                  card(
                    wide && feedback == null
                        ? (c.maxHeight - 48).clamp(0.0, 4000.0)
                        : 0,
                  ),
                  if (wide && feedback != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                      child: feedback,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!wide && feedback != null) ...[
          const SizedBox(height: 8),
          feedback,
        ],
      ],
    );
    if (!wide) return main;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: main),
        const SizedBox(width: 20),
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < sideCards.length; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  sideCards[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
