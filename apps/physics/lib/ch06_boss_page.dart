// 第六章 Boss「宝石称重综合挑战」页面（PH-605）。
//
// 流程与第一章一致（docs/product/physics.md 第 2.2、2.3 节）：
// 挑战 → 未达门槛则标出薄弱知识点 → 补救关全部答对 → 可再次挑战 → 通过后结束。
// 不设时限与连击加成（docs/product/physics-ch6-new-gameplay-design.md 第 3.1 节）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'boss_figure.dart';
import 'ch06_boss_logic.dart';
import 'core/catalog.dart';
import 'physics_settlement.dart';
import 'data/ch06_boss_questions.dart' show Ch06BossTexts;
import 'story/race_story.dart' show StorySegment;
import 'story/story_data.dart';
import 'story/story_chain.dart';

class Ch06BossPage extends StatefulWidget {
  const Ch06BossPage({
    super.key,
    required this.questions,
    required this.reserve,
    required this.texts,
    this.onPassed,
  });

  final List<Ch06BossQuestion> questions;
  final Map<Ch06BossPoint, Ch06BossQuestion> reserve;

  /// 页面固定文案（PH-IN-24：来自 ch06-boss-page.json）。
  final Ch06BossTexts texts;

  /// 章 Boss 通过时回调一次（入口据此开放下一章，physics.md 第 3 节）。
  final VoidCallback? onPassed;

  @override
  State<Ch06BossPage> createState() => _Ch06BossPageState();
}

enum _Phase { challenge, failed, remediation, cleared }

class _Ch06BossPageState extends State<Ch06BossPage> {
  _Phase _phase = _Phase.challenge;
  late Ch06BossAttempt _attempt = Ch06BossAttempt(widget.questions);
  int _index = 0;
  int? _chosen;

  /// 本章目录项（第六章）：章名与章号标签读目录，不写死。
  CatalogUnit get _unit => PhysicsCatalog.current.unit(6);

  Ch06BossTexts get t => widget.texts;

  List<Ch06BossPoint> _weak = const [];
  List<Ch06BossQuestion> _remediation = const [];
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
      _remediation = ch06RemediationFor(_weak, widget.reserve);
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
      _attempt = Ch06BossAttempt(widget.questions);
      _index = 0;
      _chosen = null;
      _weak = const [];
      _phase = _Phase.challenge;
    });
  }

  // 宝石称重第 4 段（PH-605，前置于 Boss）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openStory() async {
    final List<StorySegment> story;
    try {
      story = await loadGemStory();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [story[3]],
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
    return LessonScaffold(
      subject: 'physics',
      title: t.text('title', {'unit': _unit.title}),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch06_boss',
        kind: FeedbackTargetKind.game,
        unit: 'u6',
      ),
      trailing: LxIconButton(
        key: const Key('gem-story-open'),
        onPressed: _openStory,
        icon: Icons.auto_stories_rounded,
        tooltip: t.text('story'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
        BossFigure(hp: hp, maxHp: ch06BossMaxHp),
        const SizedBox(height: 8),
        Text(t.text('hp', {'hp': hp, 'max': ch06BossMaxHp, 'pass': ch06BossPassDamage})),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          key: const Key('boss-hp'),
          value: hp / ch06BossMaxHp,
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
          t.text('progress', {'i': _index + 1, 'n': widget.questions.length}),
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
            q.judge(chosen) ? t.text('hit') : t.text('miss', {'explanation': q.explanation}),
            style: TextStyle(
              color: q.judge(chosen) ? LxColors.correct : LxColors.error,
            ),
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            onPressed: _nextChallenge,
            label: t.text(isLast ? 'viewResult' : 'next'),
          ),
        ],
      ],
    );
  }

  Widget _buildFailed(BuildContext context) {
    final names = _weak.map((p) => p.title).join(t.text('weakSep'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.text('failedTitle', {'damage': _attempt.damage, 'pass': ch06BossPassDamage}),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Text(t.text('weak', {'names': names})),
        const SizedBox(height: 8),
        Text(t.text('remediateIntro')),
        const SizedBox(height: 16),
        LxButton.primary(
          key: const Key('boss-remediate'),
          onPressed: _startRemediation,
          label: t.text('remediate'),
        ),
      ],
    );
  }

  Widget _buildRemediation(BuildContext context) {
    if (_remIndex >= _remediation.length) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.text('remDone')),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const Key('boss-retry'),
            onPressed: _restartBoss,
            label: t.text('retryBoss'),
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
          t.text('remProgress', {'i': _remIndex + 1, 'n': _remediation.length, 'point': q.point.title}),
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
          Text(t.text('remRight'), style: const TextStyle(color: LxColors.correct)),
          const SizedBox(height: 12),
          LxButton.primary(onPressed: _nextRemediation, label: t.text('next')),
        ],
        if (chosen != null && !correct) ...[
          Text(
            t.text('remWrong', {'explanation': q.explanation}),
            style: const TextStyle(color: LxColors.error),
          ),
          const SizedBox(height: 12),
          LxButton.secondary(
            onPressed: _retryRemediation,
            label: t.text('retry'),
          ),
        ],
      ],
    );
  }

  Widget _buildCleared(BuildContext context) {
    return PhysicsSettlement(
      results: _attempt.results,
      summaryLine: t.text('cleared', {
        'damage': _attempt.damage,
        'chapter': _unit.chapterLabel,
      }),
      learned: [
        for (final p in {
          for (var i = 0; i < _attempt.results.length; i++)
            widget.questions[i].point,
        })
          SettlementLearnedItem(
            title: p.title,
            explanation: widget.questions
                .firstWhere((q) => q.point == p)
                .explanation,
          ),
      ],
      nextLabel: t.text('back'),
      onNext: () => Navigator.of(context).maybePop(),
      onBackToLesson: () => Navigator.of(context).maybePop(),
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
          ChoiceTile(
            key: Key('$keyPrefix-$i'),
            subject: 'physics',
            label: options[i],
            state: i == chosen ? ChoiceState.selected : ChoiceState.normal,
            onTap: answered ? null : () => onPick(i),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
