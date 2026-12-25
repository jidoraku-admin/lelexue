// 第一章 Boss「机械运动综合挑战」页面。
//
// 流程（docs/product/physics.md 第 2.2、2.3 节）：
// 挑战 → 未达门槛则标出薄弱知识点 → 补救关全部答对 → 可再次挑战 → 通过后结束。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch01_boss_logic.dart';
import 'feedback_entry.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'boss_figure.dart';
import 'core/catalog.dart';
import 'physics_settlement.dart';

class Ch01BossPage extends StatefulWidget {
  const Ch01BossPage({
    super.key,
    required this.questions,
    required this.reserve,
    required this.texts,
    this.onPassed,
  });

  final List<BossQuestion> questions;
  final Map<BossPoint, BossQuestion> reserve;

  /// 页面文案（数据文件 texts；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 章 Boss 通过时回调一次（入口据此开放下一章，physics.md 第 3 节）。
  final VoidCallback? onPassed;

  @override
  State<Ch01BossPage> createState() => _Ch01BossPageState();
}

enum _Phase { challenge, failed, remediation, cleared }

class _Ch01BossPageState extends State<Ch01BossPage> {
  /// 取文案并代入占位符；缺键直接报错。
  String _t(String key, [Map<String, Object> args = const {}]) {
    var t = widget.texts[key];
    if (t == null) throw StateError('Boss 页面文案缺少 $key');
    args.forEach((k, v) => t = t!.replaceAll('{$k}', '$v'));
    return t!;
  }

  _Phase _phase = _Phase.challenge;
  late BossAttempt _attempt = BossAttempt(widget.questions);
  int _index = 0;

  /// 本章目录项（第一章）：章名与章号标签读目录，不写死。
  CatalogUnit get _unit => PhysicsCatalog.current.unit(1);
  int? _chosen;

  List<BossPoint> _weak = const [];
  List<BossQuestion> _remediation = const [];
  int _remIndex = 0;

  // ---- 挑战 ----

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

  // ---- 补救 ----

  void _startRemediation() {
    setState(() {
      _remediation = remediationFor(_weak, widget.reserve);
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
      _attempt = BossAttempt(widget.questions);
      _index = 0;
      _chosen = null;
      _weak = const [];
      _phase = _Phase.challenge;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _t('title', {'unit': _unit.title}),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch01_boss',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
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
        BossFigure(hp: hp, maxHp: bossMaxHp),
        const SizedBox(height: 8),
        Text(_t('hp', {'hp': hp, 'max': bossMaxHp, 'pass': bossPassDamage})),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          key: const Key('boss-hp'),
          value: hp / bossMaxHp,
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
          _t('questionNo', {'n': _index + 1, 'total': widget.questions.length}),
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
            q.judge(chosen)
                ? _t('hit')
                : _t('miss', {'explanation': q.explanation}),
            style: TextStyle(
              color: q.judge(chosen) ? LxColors.correct : LxColors.error,
            ),
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            onPressed: _nextChallenge,
            label: isLast ? _t('seeResult') : _t('next'),
          ),
        ],
      ],
    );
  }

  Widget _buildFailed(BuildContext context) {
    final names = _weak
        .map((p) => _t('point.${p.name}.title'))
        .join(_t('weakJoin'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _t('failed', {'damage': _attempt.damage, 'pass': bossPassDamage}),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Text(_t('weak', {'names': names})),
        const SizedBox(height: 8),
        Text(_t('remediateHint')),
        const SizedBox(height: 16),
        LxButton.primary(
          key: const Key('boss-remediate'),
          onPressed: _startRemediation,
          label: _t('remediate'),
        ),
      ],
    );
  }

  Widget _buildRemediation(BuildContext context) {
    if (_remIndex >= _remediation.length) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_t('remediated')),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const Key('boss-retry'),
            onPressed: _restartBoss,
            label: _t('retry'),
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
          _t('remProgress', {
            'n': _remIndex + 1,
            'total': _remediation.length,
            'point': _t('point.${q.point.name}.title'),
          }),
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
          Text(_t('remRight'), style: const TextStyle(color: LxColors.correct)),
          const SizedBox(height: 12),
          LxButton.primary(onPressed: _nextRemediation, label: _t('next')),
        ],
        if (chosen != null && !correct) ...[
          Text(
            _t('remWrong', {'explanation': q.explanation}),
            style: const TextStyle(color: LxColors.error),
          ),
          const SizedBox(height: 12),
          LxButton.secondary(
            onPressed: _retryRemediation,
            label: _t('remTryAgain'),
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
          _t('cleared', {
            'damage': _attempt.damage,
            'chapter': _unit.chapterLabel,
          }),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Text(_t('principles'), style: Theme.of(context).textTheme.labelLarge),
        for (final p in _attempt.usedPoints)
          Text(
            _t('principleLine', {'principle': _t('point.${p.name}.principle')}),
            key: Key('boss-principle-${p.name}'),
          ),
        const SizedBox(height: 16),
        PhysicsSettlement(
          key: const Key('boss-settlement'),
          results: _attempt.results,
          learned: [
            for (final p in _attempt.usedPoints)
              SettlementLearnedItem(
                title: _t('point.${p.name}.title'),
                explanation: _t('point.${p.name}.principle'),
              ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          nextLabel: _t('back'),
          onBackToLesson: () => Navigator.of(context).maybePop(),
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
