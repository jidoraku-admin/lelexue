import 'package:material_ui/material_ui.dart';

import '../content/chemistry_guide.dart';
import '../content/question.dart';
import '../scoring/chemistry_scoring.dart';

/// 学科内选择题页面（E1、E3 共用）。答对与答错都给出原理解释，不扣分。
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.title,
    required this.questions,
    required this.scoring,
    this.safetyNotice,
    this.guideOpening = guideOpeningLine,
    this.guideCleared = guideClearedLine,
  });

  final String title;
  final List<Question> questions;
  final ChemistryScoring scoring;

  /// 安全提示：不为空时在每一题（每一步）顶部常驻显示。
  final String? safetyNotice;

  /// 向导（烧杯或氧博士）的开场台词，显示在第一题之前。
  final String guideOpening;

  /// 向导的通关台词，全部答完后在结果页显示。
  final String guideCleared;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  int? _selected;
  int _correctCount = 0;
  int _newMasteryCount = 0;
  bool _finished = false;

  Question get _current => widget.questions[_index];

  void _choose(int option) {
    if (_selected != null) return;
    final q = _current;
    final correct = q.isCorrect(option);
    final reached = widget.scoring.recordAnswer(
      knowledgePointId: q.knowledgePointId,
      level: q.level,
      correct: correct,
      answeredAt: DateTime.now().toUtc(),
      newContext: q.level == 3,
      questionId: q.id,
    );
    setState(() {
      _selected = option;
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
        _selected = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _finished ? _buildSummary() : _buildQuestion(),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion() {
    final q = _current;
    final answered = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('向导提醒：$guideSafetyLine', key: const Key('guide-safety')),
        const SizedBox(height: 12),
        if (widget.safetyNotice != null) ...[
          _SafetyBanner(text: widget.safetyNotice!),
          const SizedBox(height: 12),
        ],
        if (_index == 0) ...[
          Text('向导：${widget.guideOpening}', key: const Key('guide-opening')),
          const SizedBox(height: 12),
        ],
        Text(
          '第 ${_index + 1} / ${widget.questions.length} 题',
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 12),
        Text(
          q.prompt,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        // 手机单列、宽屏（内容区≥600）两列；作答按钮高≥48、字号≥18。
        LayoutBuilder(
          builder: (context, c) {
            final twoCols = c.maxWidth >= 600;
            final w = twoCols ? (c.maxWidth - 8) / 2 : c.maxWidth;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < q.options.length; i++)
                  SizedBox(
                    width: w,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        minimumSize: const Size.fromHeight(48),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      onPressed: answered ? null : () => _choose(i),
                      child: Text(q.options[i]),
                    ),
                  ),
              ],
            );
          },
        ),
        if (answered) ...[
          const SizedBox(height: 8),
          Text(
            _selected == q.answerIndex
                ? '答对了。'
                : '再想想。正确答案是：${q.options[q.answerIndex]}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(q.explanation),
          if (_selected != q.answerIndex) ...[
            const SizedBox(height: 4),
            Text('向导：$guideWrongLine', key: const Key('guide-wrong')),
          ],
          const Spacer(),
          ElevatedButton(
            onPressed: _next,
            child: Text(_index + 1 >= widget.questions.length ? '查看结果' : '下一题'),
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
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('本轮新达到掌握门槛：$_newMasteryCount 个（掌握草稿待数据平台发布）'),
        const SizedBox(height: 12),
        Text('向导：${widget.guideCleared}', key: const Key('guide-cleared')),
        const Spacer(),
        ElevatedButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('返回'),
        ),
      ],
    );
  }
}

class _SafetyBanner extends StatelessWidget {
  const _SafetyBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('safety-notice'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        border: Border.all(color: Colors.orange),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text('安全提示：$text')),
        ],
      ),
    );
  }
}
