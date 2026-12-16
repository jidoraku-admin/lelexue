// 数据驱动的选择题关卡页面：题目、文案与反馈都来自关卡数据文件（决定 0024）。
// 玩法与原第二章概念关一致：每题只能作答一次，答错给出追问，最后显示答对数。
import 'package:material_ui/material_ui.dart';

import 'data/choice_level.dart';
import 'lamp/lamp_guide.dart';
import 'story/race_story.dart';
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';

class ChoiceLevelPage extends StatefulWidget {
  const ChoiceLevelPage({
    super.key,
    required this.level,
    this.story,
    this.onFinished,
    this.onGoLearn,
  });

  /// 回到本课学习（PH-IN-15）：参数为落点屏号；为空则不显示「先去学」入口。
  final void Function(int screen)? onGoLearn;

  /// 做完全部题目时回调一次（PH-IN-10：按课记录已通过步骤）。
  final VoidCallback? onFinished;

  final ChoiceLevel level;

  /// 可选的前置动画故事段（PH-206）；为空则不显示入口。
  final StorySegment? story;

  @override
  State<ChoiceLevelPage> createState() => _ChoiceLevelPageState();
}

class _ChoiceLevelPageState extends State<ChoiceLevelPage> {
  final List<bool> _results = [];
  // 题目顺序（先学后练模式下，答错的题在本组末尾追加一次再来，PH-IN-15）。
  late final List<int> _order = [
    for (var i = 0; i < widget.level.questions.length; i++) i,
  ];
  final Set<int> _retried = {};
  int _combo = 0;
  int _bestCombo = 0;
  int _learned = 0; // 再来一次时答对的题数
  int _index = 0;
  int? _chosen;
  final LampController _lamp = LampController();

  @override
  void dispose() {
    _lamp.dispose();
    super.dispose();
  }

  List<ChoiceQuestion> get _questions => widget.level.questions;
  bool get _learnFirst => widget.onGoLearn != null;
  bool get _isRetry => _index >= _questions.length;
  ChoiceQuestion get _current => _questions[_order[_index]];
  bool get _finished => _index >= _order.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    final ok = _current.judge(i);
    final qi = _order[_index];
    final retry = _isRetry;
    setState(() {
      _chosen = i;
      if (!retry) _results.add(ok);
      if (ok) {
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
        if (retry) _learned++;
      } else {
        _combo = 0;
        // 答错：本组末尾再来一次（每题只追加一次，不出失败画面）。
        if (_learnFirst && _retried.add(qi)) _order.add(qi);
      }
    });
    // 灯灯联动：答对鼓励；答错先问再讲，不显示正确答案。
    if (ok) {
      _lamp.correct();
      // 答对自动进下一题（A3）；不计时催促，只是短暂停留。
      if (_learnFirst) {
        final at = _index;
        Future<void>.delayed(const Duration(milliseconds: 900), () {
          if (mounted && _index == at && _answered) _next();
        });
      }
    } else {
      _lamp.wrong(null);
    }
  }

  void _next() {
    _lamp.userActed();
    setState(() {
      _index++;
      _chosen = null;
    });
    if (_finished) widget.onFinished?.call();
  }

  // 弹层可选观看，跳过或播完都不影响进度（视觉健康 0043）。
  void _openStory(StorySegment seg) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [seg],
            service: echoServiceFor(),
            animationKey: echoAnimationKey,
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: [
          if (widget.onGoLearn != null)
            TextButton(
              key: const Key('practice-go-learn'),
              onPressed: () => widget.onGoLearn!(0),
              child: const Text('先去学'),
            ),
          if (story != null)
            TextButton(
              key: const Key('echo-story-open'),
              onPressed: () => _openStory(story),
              child: const Text('看回声故事'),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 休息提示（0043 第 5 条）：随故事挂接的第二章关卡显示，可关闭。
                if (story != null) const RestReminderBanner(),
                Expanded(
                  child: _finished ? _buildSummary() : _buildQuestion(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = _current;
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isRetry
              ? '再来一次 ${_index - _questions.length + 1} / ${_order.length - _questions.length}'
              : '第 ${_index + 1} / ${_questions.length} 题',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: const TextStyle(fontSize: 20, height: 1.5)),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            // 手机单列，宽屏（≥600）两列。
            final w = c.maxWidth >= 600 ? (c.maxWidth - 12) / 2 : c.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (var i = 0; i < q.options.length; i++)
                  SizedBox(
                    width: w,
                    child: FilledButton.tonal(
                      key: Key('choice-option-$i'),
                      onPressed: _answered ? null : () => _choose(i),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      child: Text(q.options[i]),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        if (chosen != null)
          Text(
            correct ? widget.level.correctFeedback : widget.level.wrongFeedback,
            style: TextStyle(
              color: correct ? Colors.green[800] : Colors.red[800],
            ),
          ),
        if (chosen != null && !correct && widget.onGoLearn != null)
          TextButton(
            key: const Key('practice-back-to-learn'),
            onPressed: () => widget.onGoLearn!(0),
            child: const Text('回到学习'),
          ),
        const Spacer(),
        LampGuide(controller: _lamp, hintText: '先想：题目问的是什么量？'),
        const SizedBox(height: 8),
        if (_answered && !(_learnFirst && correct))
          FilledButton(onPressed: _next, child: const Text('下一题')),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('本关结束：答对 $correct / ${_results.length}'),
        if (_learnFirst) ...[
          const SizedBox(height: 8),
          Text(
            '本次学会了：${_results.length - _retried.length + _learned} / '
            '${_results.length} 题'
            '${_bestCombo >= 2 ? '，最长连对 $_bestCombo 题' : ''}',
            key: const Key('practice-learned-summary'),
          ),
        ],
      ],
    );
  }
}
