import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_guide.dart';
import '../../content/question.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 3★ 间隔复习页：一道回访题（学科内）。
///
/// 答对即计为通过一次（[ChemistryScoring.recordReview]）；答错给出正确答案与原理解释，不扣分，之后可再次安排复习。
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.question, required this.scoring});

  final Question question;
  final ChemistryScoring scoring;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int? _selected;
  bool _passed = false;
  bool _settled = false;

  void _choose(int option) {
    if (_selected != null) return;
    final q = widget.question;
    final correct = q.isCorrect(option);
    widget.scoring.recordReview(
      knowledgePointId: q.knowledgePointId,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
    );
    setState(() {
      _selected = option;
      _passed = widget.scoring.isReviewPassed(q.knowledgePointId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final selected = _selected;
    final answered = selected != null;
    if (_settled && answered) {
      return LessonScaffold(
        subject: 'chemistry',
        title: '复查（3★）',
        report: ChemReportButton(targetId: '复查（3★）'),
        phase: 1,
        showPhases: false,
        backArrow: true,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: selected == q.answerIndex ? 1 : 0,
          total: 1,
          learned: [
            SettlementLearnedItem(title: '这道复查题', explanation: q.explanation),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: '复查（3★）',
      report: ChemReportButton(targetId: '复查（3★）'),
      phase: 1,
      showPhases: false,
      backArrow: true,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ReviewDueBar(subject: 'chemistry', count: 1),
            const SizedBox(height: 12),
            const Text(
              '向导：这是之前 2★ 的回访题，答对即通过一次。',
              key: Key('review-intro'),
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            LxCard(
              child: Text(
                q.prompt,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: LxColors.text,
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ChoiceTile(
                  subject: 'chemistry',
                  label: q.options[i],
                  state: !answered
                      ? ChoiceState.normal
                      : i == q.answerIndex
                      ? ChoiceState.correct
                      : i == selected
                      ? ChoiceState.selected
                      : ChoiceState.normal,
                  onTap: answered ? null : () => _choose(i),
                ),
              ),
            if (answered) ...[
              const SizedBox(height: 8),
              Text(
                selected == q.answerIndex
                    ? (_passed ? '答对了，复查通过。' : '答对了。')
                    : '再想想。正确答案是：${q.options[q.answerIndex]}',
                key: const Key('review-result'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: LxColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                q.explanation,
                style: const TextStyle(color: LxColors.textSecondary),
              ),
              if (selected != q.answerIndex) ...[
                const SizedBox(height: 4),
                Text(
                  '向导：$guideWrongLine',
                  key: const Key('review-guide-wrong'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
              ],
              const SizedBox(height: 16),
              LxButton.primary(
                key: const Key('review-to-settlement'),
                label: '看结算',
                onPressed: () => setState(() => _settled = true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
