// 练习答题页新版版面件（只管样式，不含任何判题与进度逻辑）。
// 宽屏（≥900）：左边一张题卡（题干+选项），右栏放「本课进度」和「本题考的知识点」；
// 窄屏：单列，进度与考点缩成一行小字。插画只用淡色横幅，不抢题目。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../catalog/math_catalog.dart';
import '../units/lesson_manifest.dart';

/// 宽屏判定：屏宽 ≥ 900 用左右两栏。
bool practiceIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 900;

/// 本课场景图（没有本课图时退回单元图），没有就返回 null。
Widget? practiceSceneImage(int unitNo, int? lessonNo) =>
    (lessonNo == null ? null : SceneAssets.lesson('math', unitNo, lessonNo)) ??
    SceneAssets.unit('math', unitNo, alignment: const Alignment(0.7, 0));

/// 本课名与学习目标（目录里没有就为 null；目录未安装时也不报错）。
({String? name, String? goal}) practiceLessonInfo(int unitNo, int? lessonNo) {
  if (lessonNo == null || !MathCatalogRegistry.isInstalled) {
    return (name: null, goal: null);
  }
  String? name;
  for (final l in MathCatalogRegistry.current.lessons) {
    if (l.unitNo == unitNo && l.lessonNo == lessonNo) {
      name = l.name;
      break;
    }
  }
  return (name: name, goal: lessonGoal(unitNo, lessonNo));
}

/// 题卡顶部的淡色场景横幅：场景图压到很淡，向导和开场白放在上面。
class PracticeSceneStrip extends StatelessWidget {
  const PracticeSceneStrip({
    super.key,
    required this.unitNo,
    required this.lessonNo,
    required this.guide,
    required this.opening,
    this.height = 72,
  });

  final int unitNo;
  final int? lessonNo;
  final Widget guide;
  final Widget opening;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = LxColors.subjectColor('math');
    final image = practiceSceneImage(unitNo, lessonNo);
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
    required this.done,
    required this.total,
    this.streak,
    this.retryNo = 0,
  });
  final int done;
  final int total;
  final Widget? streak;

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
          color: LxColors.subjectColor('math'),
          trackColor: LxColors.tileEdge,
          semanticLabel: '已做 $done 题，共 $total 题',
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                retryNo > 0
                    ? '再练 $retryNo 题'
                    : '第 ${(done + 1).clamp(1, total)} / $total 题',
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
              ?streak,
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
    required this.unitNo,
    required this.lessonNo,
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
  final int unitNo;
  final int? lessonNo;
  final Animation<double> animation;
  final String Function(int shot) caption;
  final int shots;
  final bool reduce;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final image = practiceSceneImage(unitNo, lessonNo);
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
                    color: LxColors.subjectColor('math')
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
    required this.label,
    required this.onTap,
    this.state = PracticeOptionState.normal,
    this.big = false,
    this.compact = false,
  });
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
    final color = LxColors.subjectColor('math');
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
