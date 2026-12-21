import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_guide.dart';
import '../../content/chemistry_unit1_drop_content.dart';
import '../../content/question.dart';
import '../../scoring/chemistry_scoring.dart';

/// 第一单元「下落选择」：一张变化的卡片从上方落下，学生把它投进「化学变化」或「物理变化」的箱子。
///
/// 无时间限制，不计时、不扣分。答对与答错都给出原理解释（设计：每次错误给出一条原理解释，不扣分）。
/// 计分与 QuizPage 一致，经 [ChemistryScoring.recordAnswer] 记录 1★ 掌握草稿。
class U1DropSelectPage extends StatefulWidget {
  const U1DropSelectPage({
    super.key,
    required this.scoring,
    required this.questions,
    this.title = 'U1 下落选择 物理变化与化学变化',
  });

  final ChemistryScoring scoring;
  final List<Question> questions;
  final String title;

  @override
  State<U1DropSelectPage> createState() => _U1DropSelectPageState();
}

class _U1DropSelectPageState extends State<U1DropSelectPage> {
  int _index = 0;
  int? _chosen;
  int _correctCount = 0;
  int _newMasteryCount = 0;
  bool _finished = false;

  Question get _current => widget.questions[_index];

  void _drop(int option) {
    if (_chosen != null) return;
    final q = _current;
    final correct = q.isCorrect(option);
    final reached = widget.scoring.recordAnswer(
      knowledgePointId: q.knowledgePointId,
      level: q.level,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
    );
    setState(() {
      _chosen = option;
      if (correct) _correctCount++;
      if (reached) _newMasteryCount++;
    });
  }

  void _next() {
    if (_index + 1 >= widget.questions.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _index++;
        _chosen = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      phase: 1,
      step: _finished ? 0 : _index + 1,
      total: _finished ? 0 : widget.questions.length,
      onClose: () => Navigator.of(context).maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary() : _buildRound(),
      ),
    );
  }

  Widget _buildRound() {
    final q = _current;
    final answered = _chosen != null;
    final cardAlignment = !answered
        ? const Alignment(0, -0.75)
        : Alignment(_chosen == u1DropChemicalIndex ? -0.55 : 0.55, 0.45);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('向导提醒：$guideSafetyLine', key: const Key('guide-safety'), style: const TextStyle(color: LxColors.text)),
        const SizedBox(height: 12),
        if (_index == 0) ...[
          Text('向导：$guideOpeningLine', key: const Key('guide-opening'), style: const TextStyle(color: LxColors.text)),
          const SizedBox(height: 12),
        ],
        Expanded(
          child: Stack(
            children: [
              AnimatedAlign(
                key: const Key('drop-card'),
                alignment: cardAlignment,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeIn,
                child: SizedBox(
                  width: 240,
                  child: LxCard(
                    padding: const EdgeInsets.all(12),
                    outlineColor: LxColors.subjectColor('chemistry'),
                    child: Text(
                      q.prompt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: LxButton.secondary(
                key: const Key('bin-chemical'),
                onPressed: answered ? null : () => _drop(u1DropChemicalIndex),
                label: u1DropOptions[u1DropChemicalIndex],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LxButton.secondary(
                key: const Key('bin-physical'),
                onPressed: answered ? null : () => _drop(u1DropPhysicalIndex),
                label: u1DropOptions[u1DropPhysicalIndex],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (answered) ...[
          Text(
            _chosen == q.answerIndex
                ? '答对了。'
                : '再想想。正确答案是：${q.options[q.answerIndex]}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(q.explanation, key: const Key('drop-explanation'), style: const TextStyle(color: LxColors.text)),
          if (_chosen != q.answerIndex) ...[
            const SizedBox(height: 4),
            Text(
              '向导：${q.level == 2 ? guideLevel2WrongLine : guideWrongLine}',
              key: const Key('guide-wrong'),
            ),
          ],
          const SizedBox(height: 12),
          LxButton.primary(
            onPressed: _next,
            label: _index + 1 >= widget.questions.length ? '查看结果' : '下一题',
          ),
        ],
      ],
    );
  }

  Widget _buildSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '本轮答对 $_correctCount / ${widget.questions.length}',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Text('本轮新达到掌握门槛：$_newMasteryCount 个（掌握草稿待数据平台发布）', style: const TextStyle(color: LxColors.text)),
        const SizedBox(height: 12),
        Text('向导：$guideClearedLine', key: const Key('guide-cleared'), style: const TextStyle(color: LxColors.text)),
        const Spacer(),
        LxButton.primary(
          onPressed: () => Navigator.of(context).maybePop(),
          label: '返回',
        ),
      ],
    );
  }
}
