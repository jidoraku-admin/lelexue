// MA-106：数学各玩法过关页统一接入共通结算页（SettlementPanel）。
// 乐乐按成绩换表情，星级随首次正确率，「这一局学到了什么」点开看本题已有的提示文字，不另写。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../mastery/mastery_tracker.dart';

/// 课内步骤流转（MA-106 重开补充二）：由课页外壳放在练习页之上，
/// 结算页的「下一步」据此跳到本课下一个练习；最后一个练习则回到课。
class MathStepFlow extends InheritedWidget {
  const MathStepFlow({
    super.key,
    required this.onNext,
    required this.isLast,
    required super.child,
    this.onSettled,
    this.onResult,
    this.nextName,
    this.dare = false,
    this.leaveIsNext = false,
  });

  /// 闯关里的一关：1～2 题的小关结算星数按 [mathDareStars]（一次过 3 星、错过再做对 2 星，不出 0 星）。
  final bool dare;

  final VoidCallback onNext;
  final bool isLast;

  /// 闯关地图里的一关：结算页的「回到课」与主按钮一样要把这一关交回地图（记通过、回地图），
  /// 不能只关掉本页留下「开始这一关」介绍页（MA-306）。
  final bool leaveIsNext;

  /// 本课下一个活动的名字（如「应用挑战」）；有则主按钮写「下一步：应用挑战」，没有写「下一步」。
  final String? nextName;

  /// 结算主按钮文案：最后一步「完成，回到课」；有下一活动写「下一步：名字」（共通叫法表）。
  String get nextLabel => isLast
      ? UxLabels.finishBackToLesson
      : (nextName == null ? UxLabels.next : UxLabels.nextActivity(nextName!));

  /// 本步结算页出现时调用（MA-191）：上层据此记「这一步做完了」，课页行上打 ✓，刷新后仍在。
  final VoidCallback? onSettled;

  /// 结算页出现时报告本局成绩（首次答对数、总题数）：闯关地图据此判「这一关过没过」，不再只要走到结算就算过。
  final void Function(int firstTryCorrect, int total)? onResult;

  /// 结算页出现后上报成绩（下一帧，避免在 build 里改状态）。
  void reportResult(int firstTryCorrect, int total) {
    final f = onResult;
    if (f == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => f(firstTryCorrect, total),
    );
  }

  static MathStepFlow? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MathStepFlow>();

  @override
  bool updateShouldNotify(MathStepFlow old) =>
      old.onNext != onNext ||
      old.isLast != isLast ||
      old.nextName != nextName ||
      old.dare != dare ||
      old.leaveIsNext != leaveIsNext ||
      old.onSettled != onSettled ||
      old.onResult != onResult;
}

/// 过关页。保持各玩法原有的 `<prefix>-rest` / `<prefix>-summary` Key；
/// [learned] 取各题已有的讲解（提示）文字；[onBack] 有则显示「回到课」；[onReplay] 有则显示「再玩一组」，
/// 此时星级用本组的 [firstTryCorrect]/[total]（不含上一组）。
Widget mathSettlement({
  required String prefix,
  required MasteryTracker tracker,
  List<SettlementLearnedItem> learned = const [],
  VoidCallback? onBack,
  VoidCallback? onReplay,
  int? firstTryCorrect,
  int? total,
}) {
  return Builder(
    builder: (context) {
      final flow = MathStepFlow.maybeOf(context);
      final settled = flow?.onSettled;
      if (settled != null) {
        // 结算页一出现就记事实；上层按「已记过」去重，重复重建不会重复写。
        WidgetsBinding.instance.addPostFrameCallback((_) => settled());
      }
      flow?.reportResult(
        firstTryCorrect ?? tracker.totalCorrect,
        total ?? tracker.totalAttempts,
      );
      return _settlement(
        prefix: prefix,
        tracker: tracker,
        learned: learned,
        onBack: (flow?.leaveIsNext ?? false) ? flow?.onNext : onBack,
        onReplay: onReplay,
        firstTryCorrect: firstTryCorrect,
        total: total,
        onNext: flow?.onNext,
        nextLabel: flow?.nextLabel ?? UxLabels.next,
        isLast: flow?.isLast ?? false,
        dare: flow?.dare ?? false,
      );
    },
  );
}

/// 结算主体。一题都没答（点「先到这里」）时不显示「别灰心…0 题 这一轮完成啦」，换成对应文案；
/// 「下一步」不放进主体（主体会滚动），由调用方固定在底部。
Widget mathSettlementBody({
  required int firstTryCorrect,
  required int total,
  String? rewardText,
  List<SettlementLearnedItem> learned = const [],
  String learnedTitle = '这一局学到了什么',
  VoidCallback? onReplay,
  VoidCallback? onBackToLesson,
  bool pinActions = true,
  bool dare = false,
}) {
  if (total <= 0) {
    return Center(
      key: const Key('math-settlement-empty'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Mascot(MascotPose.think, size: 140),
            const SizedBox(height: 12),
            const Text(
              '这一轮还没有答题',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: LxColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '进度已经记好了，想继续随时回来。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: LxColors.textSecondary),
            ),
            if (onBackToLesson != null) ...[
              const SizedBox(height: 24),
              LxButton.secondary(label: UxLabels.backToLesson, onPressed: onBackToLesson),
            ],
          ],
        ),
      ),
    );
  }
  return _panelArea(
    firstTryCorrect: firstTryCorrect,
    total: total,
    starsOverride: mathDareStarsOverride(
      dare: dare,
      firstTryCorrect: firstTryCorrect,
      total: total,
    ),
    rewardText: rewardText,
    learned: learned,
    learnedTitle: learnedTitle,
    onReplay: onReplay,
    onBackToLesson: onBackToLesson,
  );
}

/// 手机竖屏且矮（如 360×640）：结算页内容、再玩一组、小结、应用挑战放进同一个滚动区，
/// 只把「下一步」固定在底部，免得固定区把滚动区挤成一小条、「学到了什么」和「再玩一组」看不到。
bool mathCompactSettlement(BuildContext context) {
  final s = MediaQuery.sizeOf(context);
  return s.width < 500 && s.height < 700;
}

class MathCompactSettlement extends StatefulWidget {
  const MathCompactSettlement({
    super.key,
    required this.body,
    required this.extras,
    required this.pinned,
  });

  /// 结算主体（不固定按钮的那种，自己会随外层滚动）。
  final Widget body;
  final List<Widget> extras;
  final Widget pinned;

  @override
  State<MathCompactSettlement> createState() => _MathCompactSettlementState();
}

class _MathCompactSettlementState extends State<MathCompactSettlement> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('math-compact-settlement'),
    children: [
      Expanded(
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            child: Column(
              children: [
                widget.body,
                ...widget.extras,
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
      widget.pinned,
      const SizedBox(height: 8),
    ],
  );
}

/// 结算主区：版面由共通 [SettlementLayout] 负责（宽屏左乐乐星级、右错题卡；窄屏单列）。
Widget _panelArea({
  required int firstTryCorrect,
  required int total,
  int? starsOverride,
  String? rewardText,
  required List<SettlementLearnedItem> learned,
  required String learnedTitle,
  VoidCallback? onReplay,
  VoidCallback? onBackToLesson,
}) => SettlementLayout(
  firstTryCorrect: firstTryCorrect,
  total: total,
  starsOverride: starsOverride,
  rewardText: rewardText,
  learned: learned,
  learnedTitle: learnedTitle,
  onReplay: onReplay,
  onBackToLesson: onBackToLesson,
  learnedCardKey: const Key('math-settlement-learned-card'),
  // 各小游戏结算沿用原按钮文案：主按钮「下一步」固定底部，「再来一次」次按钮，「回到课」小字链接。
  replayLabel: UxLabels.replay,
  backLabel: UxLabels.backToLesson,
  backAsLink: true,
);

/// 固定在结算页底部的「下一步 / 完成，回到课」。
Widget mathSettlementNextButton(MathStepFlow? flow) {
  if (flow?.onNext == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
    child: LxButton.primary(
      key: const Key('math-settlement-next'),
      label: flow!.nextLabel,
      onPressed: flow.onNext,
    ),
  );
}

Widget _settlement({
  required String prefix,
  required MasteryTracker tracker,
  required List<SettlementLearnedItem> learned,
  required VoidCallback? onBack,
  required VoidCallback? onReplay,
  required int? firstTryCorrect,
  required int? total,
  required VoidCallback? onNext,
  required String nextLabel,
  bool isLast = false,
  bool dare = false,
}) {
  final shownCorrect = firstTryCorrect ?? tracker.totalCorrect;
  final shownTotal = total ?? tracker.totalAttempts;
  return KeyedSubtree(
    key: Key('$prefix-rest'),
    child: KeyedSubtree(
      key: Key('$prefix-summary'),
      child: Column(
        children: [
          Expanded(
            child: _panelArea(
              firstTryCorrect: shownCorrect,
              total: shownTotal,
              starsOverride: mathDareStarsOverride(
                dare: dare,
                firstTryCorrect: shownCorrect,
                total: shownTotal,
              ),
              learned: learned,
              learnedTitle: '这一局学到了什么',
              onReplay: onReplay,
              // 最后一步的「完成，回到课」就是回课，不再另放一个「回到课」（MA-106，C5）。
              onBackToLesson: (isLast && onNext != null) ? null : onBack,
            ),
          ),
          // MA-108：休息提示放在「下一步」上方，「下一步」固定在底部，不随内容滚走、不被遮。
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。',
                  key: Key('math-rest-tip'),
                  textAlign: TextAlign.center,
                ),
                if (onNext != null) ...[
                  const SizedBox(height: 12),
                  LxButton.primary(
                    key: const Key('math-settlement-next'),
                    label: nextLabel,
                    onPressed: onNext,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// 把各题的标题与提示做成「这一局学到了什么」条目；没有提示的题跳过。
List<SettlementLearnedItem> mathLearnedItems(
  Iterable<({String title, String? hint})> items,
) => [
  for (final i in items)
    if (i.hint != null && i.hint!.isNotEmpty)
      SettlementLearnedItem(title: i.title, explanation: i.hint!),
];

/// 闯关小关「过没过」（MA-303）：一般局首次答对至少拿 1 星才算过；
/// 只有 1～2 题的小关按比例会出 0 星，不合理——能走到结算（最后做对了）就算过，
/// 一次过记 3 星、错过再做对记 2 星（[mathDareStars]），不出现 0 星。只在数学的闯里算，不动共通结算页。
bool mathDarePassed(int firstTryCorrect, int total) {
  if (total <= 0) return false;
  if (total <= 2) return true;
  return settlementStars(firstTryCorrect, total) > 0;
}

/// 闯关小关的星数：1～2 题一次全对 3 星，否则 2 星；其他局沿用全站口径。
int mathDareStars(int firstTryCorrect, int total) {
  if (total <= 0) return 0;
  if (total <= 2) return firstTryCorrect >= total ? 3 : 2;
  return settlementStars(firstTryCorrect, total);
}

/// 结算页要不要改星数：只有闯关里 1～2 题的小关才改（按 [mathDareStars]），其余返回 null 沿用全站口径。
int? mathDareStarsOverride({
  required bool dare,
  required int firstTryCorrect,
  required int total,
}) => (dare && total >= 1 && total <= 2)
    ? mathDareStars(firstTryCorrect, total)
    : null;
