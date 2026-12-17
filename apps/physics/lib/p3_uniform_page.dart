// 第一章 P3「判断匀速与变速」页面：展示路程-时间数据，学生选择匀速或变速，用 uniform_motion.dart 判题。
import 'package:material_ui/material_ui.dart';

import 'concept/concept_player.dart';
import 'story/race_story.dart' show StorySegment;
import 'story/story_data.dart';
import 'core/slice_progress.dart';
import 'core/uniform_motion.dart';
import 'mastery/mastery_settlement.dart';
import 'p3_uniform_questions.dart';

class P3UniformPage extends StatefulWidget {
  const P3UniformPage({super.key, required this.questions});

  final List<UniformQuestion> questions;

  @override
  State<P3UniformPage> createState() => _P3UniformPageState();
}

class _P3UniformPageState extends State<P3UniformPage> {
  final List<bool> _results = [];
  int _index = 0;
  MotionKind? _chosen;

  bool get _finished => _index >= widget.questions.length;
  bool get _answered => _chosen != null;

  void _choose(MotionKind kind) {
    if (_answered) return;
    setState(() {
      _chosen = kind;
      _results.add(widget.questions[_index].judge(kind));
    });
  }

  // K5 匀速与变速概念动画（PH-103-d）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    // 镜头表读自 assets/data/concept-*.json（PH-IN-24）；读取失败则不弹层。
    StorySegment segment;
    try {
      segment = await loadConceptSegment(conceptK5Asset);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k5AnimationKey,
          service: k5ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _next() {
    setState(() {
      _index++;
      _chosen = null;
    });
  }

  static String feedbackFor({required bool correct}) => correct
      ? '回答正确。灯灯：「相同时间内路程相等，就是匀速。」'
      : '灯灯：「你觉得是哪里不一样？比较相同时间内走的路程，每段是否一样。」';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('第一章 机械运动 · 匀速与变速（P3）'),
        actions: [
          TextButton(
            key: const Key('concept-k5-open'),
            onPressed: _openConcept,
            child: const Text('看讲解动画'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _finished ? _buildSummary() : _buildQuestion(context),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = widget.questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '第 ${_index + 1} / ${widget.questions.length} 题',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        _DataTable(question: q),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                key: const Key('p3-uniform'),
                onPressed: _answered ? null : () => _choose(MotionKind.uniform),
                child: const Text('匀速'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonal(
                key: const Key('p3-variable'),
                onPressed: _answered
                    ? null
                    : () => _choose(MotionKind.variable),
                child: const Text('变速'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (chosen != null)
          Text(
            feedbackFor(correct: correct),
            style: TextStyle(
              color: correct ? Colors.green[800] : Colors.red[800],
            ),
          ),
        const Spacer(),
        if (_answered) FilledButton(onPressed: _next, child: const Text('下一题')),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    final passed = passesSliceLevel(correct: correct, total: _results.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('本关结束：答对 $correct / ${_results.length}'),
        const SizedBox(height: 8),
        Text(passed ? '已通关。' : '未通关：需正确率 ≥80% 且不少于 5 题。'),
        const SizedBox(height: 8),
        Text(settlementText(kind: MasteryKind.recognition, results: _results)),
        const SizedBox(height: 16),
        if (Navigator.canPop(context))
          FilledButton(
            onPressed: () => Navigator.of(context).pop(passed),
            child: const Text('返回观测区'),
          ),
      ],
    );
  }
}

/// 路程-时间数据表：第一行时间，第二行累计路程。
class _DataTable extends StatelessWidget {
  const _DataTable({required this.question});

  final UniformQuestion question;

  @override
  Widget build(BuildContext context) {
    final q = question;
    final n = q.cumulativeM.length;
    String fmt(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    return Table(
      border: TableBorder.all(color: Colors.black26),
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: [
        TableRow(
          children: [
            const Padding(padding: EdgeInsets.all(6), child: Text('时间 t / s')),
            for (var i = 0; i < n; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(fmt(q.timeAt(i))),
              ),
          ],
        ),
        TableRow(
          children: [
            const Padding(padding: EdgeInsets.all(6), child: Text('路程 s / m')),
            for (var i = 0; i < n; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(fmt(q.cumulativeM[i])),
              ),
          ],
        ),
      ],
    );
  }
}
