// 第二章 Boss「声现象综合挑战」页面（PH-204）。
//
// 流程与第一章一致（docs/product/physics.md 第 2.2、2.3 节）：
// 挑战 → 未达门槛则标出薄弱知识点 → 补救关全部答对 → 可再次挑战 → 通过后结束。
// 不设时限与连击加成（docs/product/physics-ch2-new-gameplay-design.md 第 4 节）。
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ch02_boss_logic.dart';
import 'story/echo_story.dart';
import 'story/rest_reminder.dart';
import 'story/story_chain.dart';

class Ch02BossPage extends StatefulWidget {
  const Ch02BossPage({
    super.key,
    required this.questions,
    required this.reserve,
  });

  final List<Ch02BossQuestion> questions;
  final Map<Ch02BossPoint, Ch02BossQuestion> reserve;

  @override
  State<Ch02BossPage> createState() => _Ch02BossPageState();
}

enum _Phase { challenge, failed, remediation, cleared }

class _Ch02BossPageState extends State<Ch02BossPage> {
  _Phase _phase = _Phase.challenge;
  late Ch02BossAttempt _attempt = Ch02BossAttempt(widget.questions);
  int _index = 0;
  int? _chosen;

  // 休息提示（0043 第 5 条）：页面停留累计满约 20 分钟弹出可关闭的远眺提示。
  final PhysicsRestReminder _rest = PhysicsRestReminder();
  Timer? _restTimer;
  static const Duration _restTick = Duration(minutes: 1);

  @override
  void initState() {
    super.initState();
    _restTimer = Timer.periodic(_restTick, (_) {
      _rest.addStudyTime(_restTick);
      if (_rest.shouldShow && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    super.dispose();
  }

  List<Ch02BossPoint> _weak = const [];
  List<Ch02BossQuestion> _remediation = const [];
  int _remIndex = 0;

  void _answerChallenge(int chosen) {
    if (_chosen != null) return;
    setState(() {
      _chosen = chosen;
      _attempt.answer(chosen);
    });
  }

  void _nextChallenge() {
    setState(() {
      _chosen = null;
      _index++;
      if (_index >= widget.questions.length) {
        if (_attempt.passed) {
          _phase = _Phase.cleared;
        } else {
          _weak = _attempt.weakPoints;
          _phase = _Phase.failed;
        }
      }
    });
  }

  void _startRemediation() {
    setState(() {
      _remediation = ch02RemediationFor(_weak, widget.reserve);
      _remIndex = 0;
      _chosen = null;
      _phase = _Phase.remediation;
    });
  }

  void _answerRemediation(int chosen) {
    if (_chosen != null) return;
    setState(() => _chosen = chosen);
  }

  void _retryRemediation() => setState(() => _chosen = null);

  void _nextRemediation() {
    setState(() {
      _chosen = null;
      _remIndex++;
    });
  }

  void _restartBoss() {
    setState(() {
      _attempt = Ch02BossAttempt(widget.questions);
      _index = 0;
      _chosen = null;
      _weak = const [];
      _phase = _Phase.challenge;
    });
  }

  // 回声山谷第 4 段（PH-206，前置于 Boss）：弹层可选观看，跳过或播完都不影响进度。
  void _openStory() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [echoStory[3]],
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('第二章 声现象 · 章 Boss'),
        actions: [
          TextButton(
            key: const Key('echo-story-open'),
            onPressed: _openStory,
            child: const Text('看回声故事'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_rest.shouldShow)
            Card(
              key: const Key('rest-reminder'),
              child: ListTile(
                title: const Text('已经学了约 20 分钟，看看远处，休息一下眼睛吧。'),
                trailing: TextButton(
                  key: const Key('rest-reminder-dismiss'),
                  onPressed: () => setState(_rest.dismiss),
                  child: const Text('知道了'),
                ),
              ),
            ),
          switch (_phase) {
            _Phase.challenge => _buildChallenge(context),
            _Phase.failed => _buildFailed(context),
            _Phase.remediation => _buildRemediation(context),
            _Phase.cleared => _buildCleared(context),
          },
        ],
      ),
    );
  }

  Widget _buildHpBar(BuildContext context) {
    final hp = _attempt.hp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Boss 生命值 $hp / $ch02BossMaxHp（通过需造成 $ch02BossPassDamage 点伤害）'),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          key: const Key('boss-hp'),
          value: hp / ch02BossMaxHp,
        ),
      ],
    );
  }

  Widget _buildChallenge(BuildContext context) {
    final q = widget.questions[_index];
    final chosen = _chosen;
    final isLast = _index == widget.questions.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHpBar(context),
        const SizedBox(height: 16),
        Text(
          '第 ${_index + 1} / ${widget.questions.length} 题',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _OptionList(
          keyPrefix: 'boss-option',
          options: q.options,
          chosen: chosen,
          onPick: _answerChallenge,
        ),
        const SizedBox(height: 12),
        if (chosen != null) ...[
          Text(
            q.judge(chosen) ? '命中！Boss 生命值减 1。' : '未命中。${q.explanation}',
            style: TextStyle(
              color: q.judge(chosen) ? Colors.green[800] : Colors.red[800],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _nextChallenge,
            child: Text(isLast ? '查看结果' : '下一题'),
          ),
        ],
      ],
    );
  }

  Widget _buildFailed(BuildContext context) {
    final names = _weak.map((p) => p.title).join('、');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Boss 未被击败：造成 ${_attempt.damage} / $ch02BossPassDamage 点伤害，未达通过门槛。',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Text('薄弱知识点：$names'),
        const SizedBox(height: 8),
        const Text('先完成补救关，每个薄弱知识点各答对一题，即可再次挑战。'),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('boss-remediate'),
          onPressed: _startRemediation,
          child: const Text('开始补救'),
        ),
      ],
    );
  }

  Widget _buildRemediation(BuildContext context) {
    if (_remIndex >= _remediation.length) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('补救完成，可以再次挑战 Boss。'),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('boss-retry'),
            onPressed: _restartBoss,
            child: const Text('再次挑战 Boss'),
          ),
        ],
      );
    }
    final q = _remediation[_remIndex];
    final chosen = _chosen;
    final correct = chosen != null && q.judge(chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '补救 ${_remIndex + 1} / ${_remediation.length}：${q.point.title}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _OptionList(
          keyPrefix: 'rem-option',
          options: q.options,
          chosen: chosen,
          onPick: _answerRemediation,
        ),
        const SizedBox(height: 12),
        if (chosen != null && correct) ...[
          const Text('回答正确。', style: TextStyle(color: Colors.green)),
          const SizedBox(height: 12),
          FilledButton(onPressed: _nextRemediation, child: const Text('下一题')),
        ],
        if (chosen != null && !correct) ...[
          Text(
            '未答对。${q.explanation}',
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _retryRemediation,
            child: const Text('再试一次'),
          ),
        ],
      ],
    );
  }

  Widget _buildCleared(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '击败 Boss！造成 ${_attempt.damage} 点伤害，通过第二章章 Boss。',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('返回'),
        ),
      ],
    );
  }
}

/// 选项按钮组。作答后禁用全部按钮，正误由下方反馈文字说明。
class _OptionList extends StatelessWidget {
  const _OptionList({
    required this.keyPrefix,
    required this.options,
    required this.chosen,
    required this.onPick,
  });

  final String keyPrefix;
  final List<String> options;
  final int? chosen;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final answered = chosen != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          FilledButton.tonal(
            key: Key('$keyPrefix-$i'),
            onPressed: answered ? null : () => onPick(i),
            child: Text(options[i]),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
