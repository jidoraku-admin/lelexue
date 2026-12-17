// 第三章 Boss「物态变化综合挑战」页面（PH-204）。
//
// 流程与第一章一致（docs/product/physics.md 第 2.2、2.3 节）：
// 挑战 → 未达门槛则标出薄弱知识点 → 补救关全部答对 → 可再次挑战 → 通过后结束。
// 不设时限与连击加成（docs/product/physics-ch3-new-gameplay-design.md 第 5.1 节）。
import 'package:material_ui/material_ui.dart';

import 'ch03_boss_logic.dart';
import 'story/race_story.dart' show StorySegment;
import 'story/story_data.dart';
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';
import 'core/catalog.dart';

class Ch03BossPage extends StatefulWidget {
  const Ch03BossPage({
    super.key,
    required this.questions,
    required this.reserve,
    this.onPassed,
  });

  final List<Ch03BossQuestion> questions;
  final Map<Ch03BossPoint, Ch03BossQuestion> reserve;

  /// 章 Boss 通过时回调一次（入口据此开放下一章，physics.md 第 3 节）。
  final VoidCallback? onPassed;

  @override
  State<Ch03BossPage> createState() => _Ch03BossPageState();
}

enum _Phase { challenge, failed, remediation, cleared }

class _Ch03BossPageState extends State<Ch03BossPage> {
  /// 本章目录项（第 3 章）：章名与章号标签读目录，不写死。
  CatalogUnit get _unit => PhysicsCatalog.current.unit(3);

  _Phase _phase = _Phase.challenge;
  late Ch03BossAttempt _attempt = Ch03BossAttempt(widget.questions);
  int _index = 0;
  int? _chosen;

  List<Ch03BossPoint> _weak = const [];
  List<Ch03BossQuestion> _remediation = const [];
  int _remIndex = 0;

  // 雾凇工坊（PH-306）：弹层可选观看，跳过或播完都不影响进度（0043）。
  Future<void> _openStory() async {
    final List<StorySegment> story;
    try {
      story = await loadFrostStory();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: story,
            service: frostServiceFor(),
            animationKey: frostAnimationKey,
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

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
          Future.microtask(() => widget.onPassed?.call());
        } else {
          _weak = _attempt.weakPoints;
          _phase = _Phase.failed;
        }
      }
    });
  }

  void _startRemediation() {
    setState(() {
      _remediation = ch03RemediationFor(_weak, widget.reserve);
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
      _attempt = Ch03BossAttempt(widget.questions);
      _index = 0;
      _chosen = null;
      _weak = const [];
      _phase = _Phase.challenge;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_unit.title} · 章 Boss'),
        actions: [
          TextButton(
            key: const Key('frost-story-open'),
            onPressed: _openStory,
            child: const Text('看雾凇故事'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const RestReminderBanner(),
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
        Text('Boss 生命值 $hp / $ch03BossMaxHp（通过需造成 $ch03BossPassDamage 点伤害）'),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          key: const Key('boss-hp'),
          value: hp / ch03BossMaxHp,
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
            key: const Key('boss-next'),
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
          'Boss 未被击败：造成 ${_attempt.damage} / $ch03BossPassDamage 点伤害，未达通过门槛。',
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
          '击败 Boss！造成 ${_attempt.damage} 点伤害，通过${_unit.chapterLabel}章 Boss。',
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
