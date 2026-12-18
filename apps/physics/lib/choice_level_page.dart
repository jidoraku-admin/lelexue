// 数据驱动的选择题关卡页面：题目、文案与反馈都来自关卡数据文件（决定 0024）。
// 玩法与原第二章概念关一致：每题只能作答一次，答错给出追问，最后显示答对数。
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/choice_level.dart';
import 'lamp/lamp_guide.dart';
import 'lamp/lamp_texts.dart';
import 'story/race_story.dart';
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';

class ChoiceLevelPage extends StatefulWidget {
  const ChoiceLevelPage({
    super.key,
    required this.level,
    required this.lampTexts,
    this.story,
    this.onFinished,
    this.onGoLearn,
    this.initialIndex = 0,
    this.onProgress,
  });

  /// 随时可停不丢进度：从第几题继续（已越界则从头），每答完一题回调已答题数。
  final int initialIndex;
  final void Function(int answered)? onProgress;

  /// 回到本课学习（PH-IN-15）：参数为落点屏号；为空则不显示「先去学」入口。
  final void Function(int screen)? onGoLearn;

  /// 做完全部题目时回调一次（PH-IN-10：按课记录已通过步骤）。
  final VoidCallback? onFinished;

  final ChoiceLevel level;

  /// 灯灯气泡文案（lamp-ui.json）。
  final LampTexts lampTexts;

  /// 可选的前置动画故事段（PH-206）；为空则不显示入口。
  final StorySegment? story;

  @override
  State<ChoiceLevelPage> createState() => _ChoiceLevelPageState();
}

class _ChoiceLevelPageState extends State<ChoiceLevelPage> {
  final List<bool> _results = [];
  // 先学后练（PH-IN-15）：有学习入口时，答错的题排到本组末尾再来一次，
  // 答对自动进下一题，小结给连击与「本次学会了」。无学习入口时行为不变。
  late final List<ChoiceQuestion> _queue = List.of(widget.level.questions);
  final Set<ChoiceQuestion> _requeued = {};
  Timer? _autoNext;
  int _streak = 0;
  int _bestStreak = 0;
  late int _index = widget.initialIndex > 0 &&
          widget.initialIndex < widget.level.questions.length
      ? widget.initialIndex
      : 0;
  int? _chosen;
  late final LampController _lamp = LampController(texts: widget.lampTexts);

  @override
  void dispose() {
    _autoNext?.cancel();
    _lamp.dispose();
    super.dispose();
  }

  List<ChoiceQuestion> get _questions => _queue;
  bool get _learnFirst => widget.onGoLearn != null;
  bool get _finished => _index >= _questions.length;
  bool get _answered => _chosen != null;

  void _choose(int i) {
    if (_answered) return;
    final q = _questions[_index];
    final ok = q.judge(i);
    setState(() {
      _chosen = i;
      // 重做的题不重复计入首答结果。
      if (!_requeued.contains(q) || !_isRetry) _results.add(ok);
      if (ok) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
      } else {
        _streak = 0;
        if (_learnFirst && _requeued.add(q)) _queue.add(q);
      }
    });
    // 灯灯联动：答对鼓励；答错先问再讲，不显示正确答案。
    if (ok) {
      _lamp.correct();
      // 答对自动进下一题（A3）：留约 1 秒读反馈，不倒计时、不催。
      if (_learnFirst) {
        _autoNext = Timer(const Duration(milliseconds: 1200), () {
          if (mounted && _answered) _next();
        });
      }
    } else {
      _lamp.wrong(null);
    }
  }

  // 当前题是否为末尾重做（排在原题数之后）。
  bool get _isRetry => _index >= widget.level.questions.length;

  void _next() {
    _autoNext?.cancel();
    _lamp.userActed();
    setState(() {
      _index++;
      _chosen = null;
    });
    if (_finished) {
      widget.onFinished?.call();
    } else if (_index < widget.level.questions.length) {
      widget.onProgress?.call(_index);
    }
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
              child: Text(widget.level.text('goLearn')),
            ),
          if (story != null)
            TextButton(
              key: const Key('echo-story-open'),
              onPressed: () => _openStory(story),
              child: Text(widget.level.text('story')),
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
    final q = _questions[_index];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.level.text('progress', {
            'n': _index + 1,
            'total': _questions.length,
          }),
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
            child: Text(widget.level.text('backToLearn')),
          ),
        const Spacer(),
        LampGuide(controller: _lamp, hintText: widget.level.text('hint')),
        const SizedBox(height: 8),
        if (_answered) FilledButton(onPressed: _next, child: Text(widget.level.text('next'))),
      ],
    );
  }

  Widget _buildSummary() {
    final correct = _results.where((r) => r).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.level.text('summary', {
            'correct': correct,
            'total': _results.length,
          }),
        ),
        if (_learnFirst) ...[
          const SizedBox(height: 8),
          Text(
            key: const Key('practice-learned'),
            _requeued.isEmpty
                ? widget.level.text('learnedAll')
                : widget.level.text('learnedRequeued', {
                    'n': _requeued.length,
                  }),
          ),
          if (_bestStreak >= 3)
            Text(
              key: const Key('practice-streak'),
              widget.level.text('streak', {'n': _bestStreak}),
            ),
        ],
      ],
    );
  }
}
