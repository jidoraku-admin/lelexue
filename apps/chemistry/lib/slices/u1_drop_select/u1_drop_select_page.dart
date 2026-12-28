import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_guide.dart';
import '../chemistry_result.dart';
import '../../content/chemistry_unit1_drop_content.dart';
import '../../content/question.dart';
import '../../scoring/chemistry_scoring.dart';
import '../report_entry.dart';

/// 第一单元「下落选择」：一张变化的卡片从上方落下，学生把它投进「化学变化」或「物理变化」的箱子。
///
/// 卡片真的往下落（[fallSeconds] 秒落到地面）：落地前没投进箱子，或投错，卡片掉进地里，扣一格（共 [maxLives] 格，扣完不再减）。
/// 答对与答错都给出原理解释。
/// 计分与 QuizPage 一致，经 [ChemistryScoring.recordAnswer] 记录 1★ 掌握草稿。
class U1DropSelectPage extends StatefulWidget {
  const U1DropSelectPage({
    super.key,
    required this.scoring,
    required this.questions,
    this.title = '下落选择：物理变化与化学变化',
    this.fallSeconds = 12,
    this.maxLives = 3,
  });

  final int fallSeconds;
  final int maxLives;

  final ChemistryScoring scoring;
  final List<Question> questions;
  final String title;

  @override
  State<U1DropSelectPage> createState() => _U1DropSelectPageState();
}

class _U1DropSelectPageState extends State<U1DropSelectPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fall =
      AnimationController(
        vsync: this,
        duration: Duration(seconds: widget.fallSeconds),
      )..addStatusListener((st) {
        if (st == AnimationStatus.completed && _chosen == null && !_finished) {
          _drop(-1); // 落地都没投：算答错，掉进地里
        }
      });
  late int _lives = widget.maxLives;
  bool _timedOut = false;
  int _index = 0;
  int? _chosen;
  int _correctCount = 0;
  int _newMasteryCount = 0;
  bool _finished = false;

  Question get _current => widget.questions[_index];

  @override
  void initState() {
    super.initState();
    _fall.forward();
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  void _drop(int option) {
    if (_chosen != null) return;
    _fall.stop();
    final q = _current;
    final correct = option >= 0 && q.isCorrect(option);
    final reached = widget.scoring.recordAnswer(
      knowledgePointId: q.knowledgePointId,
      level: q.level,
      newContext: q.level == 3,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
    );
    setState(() {
      _chosen = option;
      _timedOut = option < 0;
      if (correct) {
        _correctCount++;
      } else if (_lives > 0) {
        _lives--;
      }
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
        _timedOut = false;
      });
      _fall.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      report: ChemReportButton(targetId: widget.title),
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
    final correct = answered && _chosen == q.answerIndex;
    final binX = _chosen == u1DropChemicalIndex ? -0.55 : 0.55;
    // 答对：落进所选箱子；答错或超时：掉进地里（画面底部之外）。
    final landed = !answered
        ? null
        : correct
        ? Alignment(binX, 0.45)
        : Alignment(_timedOut ? 0 : binX, 1.4);
    final cardChild = SizedBox(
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
    );
    final livesText = '地面 ${'■' * _lives}${'□' * (widget.maxLives - _lives)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '向导提醒：$guideSafetyLine',
          key: const Key('guide-safety'),
          style: const TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 12),
        if (_index == 0) ...[
          Text(
            '向导：$guideOpeningLine',
            key: const Key('guide-opening'),
            style: const TextStyle(color: LxColors.text),
          ),
          const SizedBox(height: 12),
        ],
        Expanded(
          child: Stack(
            children: [
              if (landed == null)
                AnimatedBuilder(
                  key: const Key('drop-card'),
                  animation: _fall,
                  builder: (_, child) => Align(
                    alignment: Alignment(0, -0.9 + 1.7 * _fall.value),
                    child: child,
                  ),
                  child: cardChild,
                )
              else
                AnimatedAlign(
                  key: const Key('drop-card'),
                  alignment: landed,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeIn,
                  child: cardChild,
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(height: 6, color: const Color(0xFF8D6E63)),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Text(
                  livesText,
                  key: const Key('drop-lives'),
                  style: const TextStyle(color: LxColors.text),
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
            correct
                ? '答对了。'
                : '${_timedOut ? '卡片落地了，' : ''}掉进地里，扣一格。再想想。正确答案是：${q.options[q.answerIndex]}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            q.explanation,
            key: const Key('drop-explanation'),
            style: const TextStyle(color: LxColors.text),
          ),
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
    return ChemistryResult(
      correct: _correctCount,
      total: widget.questions.length,
      learnedCount: _newMasteryCount,
      guideLine: guideClearedLine,
      learned: learnedFromQuestions(widget.questions),
    );
  }
}
