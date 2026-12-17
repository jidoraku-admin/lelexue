// 第一章 P4「选择参照物」页面：学生选择选项，用 FrameQuestion.judge 判题。
import 'package:material_ui/material_ui.dart';

import 'concept/concept_player.dart';
import 'story/race_story.dart' show StorySegment;
import 'story/story_data.dart';
import 'core/slice_progress.dart';

import 'mastery/mastery_settlement.dart';
import 'p4_frame_questions.dart';

class P4FramePage extends StatefulWidget {
  const P4FramePage({super.key, required this.questions});

  final List<FrameQuestion> questions;

  @override
  State<P4FramePage> createState() => _P4FramePageState();
}

class _P4FramePageState extends State<P4FramePage> {
  final List<bool> _results = [];
  int _index = 0;
  int? _chosen;

  bool get _finished => _index >= widget.questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _chosen = i;
      _results.add(widget.questions[_index].judge(i));
    });
  }

  // K3 参照物概念动画（PH-104-d）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    // 镜头表读自 assets/data/concept-*.json（PH-IN-24）；读取失败则不弹层。
    StorySegment segment;
    try {
      segment = await loadConceptSegment(conceptK3Asset);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k3AnimationKey,
          service: k3ServiceFor(),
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
      ? '回答正确。灯灯：「运动还是静止，要看选的参照物。」'
      : '灯灯：「你觉得是哪里不一样？想想所选的物体与被研究的物体之间，位置有没有变化。」';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('第一章 机械运动 · 参照物（P4）'),
        actions: [
          TextButton(
            key: const Key('concept-k3-open'),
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
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              key: Key('p4-option-$i'),
              onPressed: _answered ? null : () => _choose(i),
              child: Text(q.options[i]),
            ),
          ),
        const SizedBox(height: 4),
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
