// CH-75：生字卡「用部件拼一拼」——只含当前这个字的迷你造字。
// CH-72：外框改共通 v2 LessonScaffold，选项改 ChoiceTile，返回按钮改 LxButton。
// 无计时、无分数；拼错提示「再想想它和什么有关」，错两次高亮正确项。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show
        ChoiceState,
        ChoiceTile,
        LessonScaffold,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../domain/lesson_learn.dart';
import '../domain/workshop_bridge_session.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

class WorkshopBridgePage extends StatefulWidget {
  const WorkshopBridgePage({super.key, required this.card});

  final CharCard card;

  @override
  State<WorkshopBridgePage> createState() => _WorkshopBridgePageState();
}

class _WorkshopBridgePageState extends State<WorkshopBridgePage> {
  late final WorkshopBridgeSession _s = WorkshopBridgeSession(
    widget.card.char,
    widget.card.workshop!,
  );
  String _feedback = '看偏旁，点选能拼成这个字的那一个';

  void _pick(String o) {
    setState(() {
      switch (_s.pick(o)) {
        case BridgeOutcome.correct:
          _feedback = '拼成了！';
        case BridgeOutcome.wrong:
          _feedback = '再想想它和什么有关';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.card.workshop!;
    return LessonScaffold(
      subject: 'chinese',
      title: '用部件拼一拼',
      report: chineseReportButton(
        targetId: 'workshop_bridge',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      step: _s.isDone ? 1 : 0,
      total: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '偏旁：${b.radical}',
              key: const ValueKey('bridge-radical'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 40, color: LxColors.text),
            ),
            const SizedBox(height: 8),
            Text(
              _feedback,
              key: const ValueKey('bridge-feedback'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 16),
            if (!_s.isDone)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (final o in b.options)
                    SizedBox(
                      width: 96,
                      child: ChoiceTile(
                        key: ValueKey('bridge-option-$o'),
                        subject: 'chinese',
                        label: o,
                        state: _s.highlightAnswer && o == _s.char
                            ? ChoiceState.selected
                            : ChoiceState.normal,
                        onTap: () => _pick(o),
                      ),
                    ),
                ],
              )
            else ...[
              Text(
                _s.char,
                key: const ValueKey('bridge-result'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 120, color: LxColors.text),
              ),
              if (b.image != null)
                Image.asset(
                  b.image!,
                  height: 120,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              if (b.reason.isNotEmpty)
                Text(
                  b.reason,
                  key: const ValueKey('bridge-reason'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: LxColors.text),
                ),
              const SizedBox(height: 16),
              SizedBox(
                height: 480,
                child: SettlementPanel(
                  key: const ValueKey('bridge-settlement'),
                  completed: true,
                  firstTryCorrect: _s.wrongCount == 0 ? 1 : 0,
                  total: 1,
                  learned: [
                    SettlementLearnedItem(
                      title: '「${_s.char}」的部件',
                      explanation: b.reason.isNotEmpty
                          ? b.reason
                          : '偏旁「${b.radical}」和这个字的意思有关。',
                    ),
                  ],
                  onNext: () => Navigator.of(context).pop(),
                  onBackToLesson: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
