// 物理各玩法统一结算页（PH-IN-83）：包一层共通 SettlementPanel（S-73-a）。
// 乐乐按成绩给表情，星级随首次正确率，「下一步」「再玩一组」「回到课」按钮，
// 「这一局学到了什么」点开看讲解，讲解用本科已有文字，不另写。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'core/settle_scope.dart';

class PhysicsSettlement extends StatefulWidget {
  const PhysicsSettlement({
    super.key,
    required this.results,
    this.learned = const [],
    this.summaryLine,
    this.onNext,
    this.nextLabel = '下一步',
    this.onReplay,
    this.onBackToLesson,
    this.completed = true,
    this.learnedTitle = '这一局学到了什么',
  });

  /// 右栏卡片标题；列错题时传「这一局的错题」。
  final String learnedTitle;

  /// 每题首次作答是否答对。
  final List<bool> results;
  final List<SettlementLearnedItem> learned;

  /// 可选：一句小结或通过情况，显示在星级下方。
  final String? summaryLine;
  final VoidCallback? onNext;
  final String nextLabel;
  final VoidCallback? onReplay;
  final VoidCallback? onBackToLesson;

  /// 做完一组进入结算为 true（默认，本科所有调用点都是做完才进结算）；
  /// 中途退出、先到这里的才传 false，标题保留「别灰心，再来一次」（S-76-g）。
  final bool completed;

  @override
  State<PhysicsSettlement> createState() => _PhysicsSettlementState();
}

class _PhysicsSettlementState extends State<PhysicsSettlement> {
  @override
  void initState() {
    super.initState();
    // 做完一组才上报；中途退出（completed 为 false）不记。
    if (widget.completed) {
      final results = List<bool>.of(widget.results);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) PhysicsSettleScope.maybeOf(context)?.onSettled(results);
      });
    }
  }

  bool _wide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;

  /// 电脑版：与共用版面同样左乐乐星级、右错题/要点卡，但右卡高度随内容、两块都垂直居中，
  /// 错题少时不留大片空白（共用 SettlementLayout 会把右卡拉到满高）。
  Widget _wideBody(int correct, int total) {
    return Row(
      key: const Key('physics-settlement-wide'),
      children: [
        Expanded(
          flex: 5,
          child: SettlementPanel(
            firstTryCorrect: correct,
            total: total,
            rewardText: widget.summaryLine,
            completed: true,
            pinActions: true,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          flex: 6,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 16, 16, 8),
              child: LxCard(
                key: const Key('settlement-learned-card'),
                padding: EdgeInsets.zero,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height - 220,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: SettlementLearnedList(
                      items: widget.learned,
                      title: widget.learnedTitle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final correct = widget.results.where((r) => r).length;
    final total = widget.results.length;
    if (total <= 0) {
      return SettlementPanel(
        firstTryCorrect: 0,
        total: 0,
        rewardText: widget.summaryLine,
        learned: widget.learned,
        onNext: widget.onNext,
        nextLabel: widget.nextLabel,
        onReplay: widget.onReplay,
        onBackToLesson: widget.onBackToLesson,
        completed: widget.completed,
      );
    }
    // 共用结算版面（settlement_templates）：主区左乐乐星级、右错题/要点卡；
    // 按钮固定在底栏——没到 1★ 主按钮是「再练一组」，到了是「下一步」。
    final reached = settlementStars(correct, total) >= 1;
    final forwardTap =
        widget.onNext ??
        widget.onBackToLesson ??
        () => Navigator.of(context).maybePop();
    final forward = (
      label: widget.onNext != null ? widget.nextLabel : '回到课',
      key: const Key('physics-settlement-next'),
      onTap: forwardTap,
    );
    final replayTap = widget.onReplay;
    final showBackLink = widget.onNext != null && widget.onBackToLesson != null;
    final body = Column(
      children: [
        Expanded(
          child: _wide(context) && widget.learned.isNotEmpty
              ? _wideBody(correct, total)
              : SettlementLayout(
                  firstTryCorrect: correct,
                  total: total,
                  rewardText: widget.summaryLine,
                  learned: widget.learned,
                  learnedTitle: widget.learnedTitle,
                ),
        ),
        if (replayTap != null)
          LessonBottomBar(
            reached: reached,
            replay: (
              label: reached ? '再玩一组' : '再练一组',
              key: const Key('physics-replay'),
              onTap: replayTap,
            ),
            forward: forward,
          )
        else
          Padding(
            key: const Key('settlement-bottom-bar'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Center(
              child: SizedBox(
                width: 300,
                child: LxButton.primary(
                  key: forward.key,
                  label: forward.label,
                  onPressed: forward.onTap,
                ),
              ),
            ),
          ),
        if (showBackLink)
          TextButton(
            key: const Key('physics-back-lesson'),
            onPressed: widget.onBackToLesson,
            style: TextButton.styleFrom(minimumSize: const Size(88, 44)),
            child: const Text('回到课'),
          ),
      ],
    );
    // 有的页面把结算放在可滚动区里（高度不限）：给一个够高的框，底栏仍在框底。
    return LayoutBuilder(
      builder: (context, box) => box.maxHeight.isFinite
          ? body
          : SizedBox(
              height: (MediaQuery.sizeOf(context).height - 140).clamp(520, 900),
              child: body,
            ),
    );
  }
}
