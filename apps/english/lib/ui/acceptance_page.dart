import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/analytics_recorder.dart';
import '../data/progress_store.dart';
import '../domain/analytics.dart';
import '../domain/acceptance_blueprint.dart';
import '../domain/boss_battle.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import '../domain/unit_acceptance.dart';
import 'remediation_page.dart';
import 'review_hub_page.dart';
import '../domain/unlock_all.dart';

/// 单元验收页（features §3）：生成验收卷，逐题作答，判分后显示分数率与失分知识点。
/// 每天最多 [acceptanceDailyLimit] 次，两次之间至少间隔 [acceptanceMinInterval]。
/// 返回 true 表示验收记录已保存，地图需要刷新。
///
/// 未通过时安排补救（[RemediationPage]），补救全部完成后才能再次验收。
class AcceptancePage extends StatefulWidget {
  const AcceptancePage({
    super.key,
    required this.unit,
    required this.progress,
    required this.store,
    this.bank = const [],
    this.level = 'primary',
    this.unitAsset,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final Unit unit;
  final Progress progress;
  final ProgressStore store;

  /// 验收卷题库（question_bank/`unit<N>_choose.json`），优先从中抽学生没做过的题（中事 A2）。
  final List<Question> bank;

  /// 学段（primary/junior/senior），决定 Boss 攻击间隔（12.3b）。
  final String level;

  /// 单元数据文件路径：等待期间「先去复习」打开复习页时，听写按它出词。
  final String? unitAsset;

  /// 当前时间来源，测试可注入。
  final DateTime Function() clock;

  @override
  State<AcceptancePage> createState() => _AcceptancePageState();
}

class _AcceptancePageState extends State<AcceptancePage> {
  static const _gate = UnitAcceptance();

  /// 含验收题库的单元：补救清单和补救页都用它，才找得到带知识点的题。
  late final Unit _merged = unitWithBank(widget.unit, widget.bank);

  AcceptancePaper? _paper;
  String? _blocked;
  bool _remediationDone = false;
  int _index = 0;
  final Map<String, int> _answers = {};
  AcceptanceResult? _result;
  bool _saved = false;
  BossBattle? _boss;
  String? _bossNote;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  /// 判断能否开始；能开始时生成验收卷。补救完成后会再次调用。
  void _prepare() {
    _blocked = _blockReason();
    if (_blocked == null) {
      try {
        _paper = generateAcceptancePaper(
          unit: widget.unit,
          practicedQuestionIds: {
            for (final a in widget.progress.attempts) a.questionId,
          },
          bank: widget.bank,
          rotation: widget.progress.acceptanceAttempts.length,
        );
      } on AcceptanceException catch (e) {
        _blocked = '暂时无法生成验收卷：${e.message}';
      }
    }
  }

  /// 按 features §3 检查能否开始；返回不能开始的原因，能开始时返回 null。
  String? _blockReason() {
    if (englishUnlockAll) return null;
    if (widget.progress.remediationPending) {
      return '这次验收未通过，请先完成补一补练习，再来挑战验收。';
    }
    final now = widget.clock();
    final attempts = widget.progress.acceptanceAttempts;
    final today = attempts
        .where((t) => _sameDay(t.toLocal(), now.toLocal()))
        .length;
    final last = attempts.isEmpty
        ? null
        : attempts.reduce((a, b) => a.isAfter(b) ? a : b);
    if (_gate.canAttempt(
      attemptsToday: today,
      remediationPending: widget.progress.remediationPending,
      lastAttemptAt: last,
      now: now,
    )) {
      return null;
    }
    if (today >= acceptanceDailyLimit) {
      return '今天的验收次数已用完（每天最多 $acceptanceDailyLimit 次），明天再来。';
    }
    final wait = last == null
        ? acceptanceMinInterval
        : acceptanceMinInterval - now.difference(last);
    final mins = wait.inMinutes < 1
        ? 1
        : wait.inMinutes + (wait.inSeconds % 60 > 0 ? 1 : 0);
    final h = mins ~/ 60;
    final m = mins % 60;
    final text = h > 0 ? (m > 0 ? '$h 小时 $m 分' : '$h 小时') : '$m 分';
    return '$text后可以再考。先去复习一会儿吧。';
  }

  /// 今天还剩几次验收挑战（12.5），只用于开始页提示。
  int _remainingToday() {
    final now = widget.clock().toLocal();
    final today = widget.progress.acceptanceAttempts
        .where((t) => _sameDay(t.toLocal(), now))
        .length;
    final left = acceptanceDailyLimit - today;
    return left < 0 ? 0 : left;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _start() async {
    widget.progress.recordAcceptance(widget.clock());
    await widget.store.save(widget.progress);
    setState(() {
      _index = 0;
      _answers.clear();
      _result = null;
      _saved = true;
      _boss = BossBattle.start(total: _paper!.total, level: widget.level);
      _bossNote = null;
    });
  }

  /// 把本题结果交给 Boss（12.3a/b）：只改变视听表现，判分仍由 grade 完成。
  void _hitBoss(Question q) {
    final boss = _boss;
    if (boss == null) return;
    final step = boss.answer(correct: _answers[q.id] == q.answer);
    _boss = step.state;
    _bossNote = step.shieldBroken
        ? '护盾破碎！'
        : step.shieldRaised
        ? 'Boss 升起了护盾，下一题是关键题'
        : step.attacked
        ? 'Boss 发动攻击（不扣任何东西）'
        : null;
  }

  Future<void> _submit() async {
    final paper = _paper!;
    final result = _gate.grade(paper, _answers);
    if (!result.passed) {
      final ids = _gate.remediationQuestions(_merged, result).map((q) => q.id);
      widget.progress.startAcceptanceRemediation(ids);
      await widget.store.save(widget.progress);
    } else {
      widget.progress.markAcceptancePassed();
      await widget.store.save(widget.progress);
    }
    unawaited(
      AnalyticsRecorder.instance.track(
        AnalyticsEventType.acceptanceSubmit,
        unitCode: widget.unit.code,
        props: {
          'passed': result.passed,
          'correct': result.correct,
          'total': result.total,
        },
      ),
    );
    if (!mounted) return;
    setState(() {
      _result = result;
    });
  }

  Future<void> _openRemediation() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RemediationPage(
          unit: _merged,
          progress: widget.progress,
          store: widget.store,
        ),
      ),
    );
    if (!mounted) return;
    if (done == true) {
      setState(() {
        _remediationDone = true;
        _prepare();
      });
    }
  }

  Future<void> _openReview() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewHubPage(
          unit: widget.unit,
          progress: widget.progress,
          store: widget.store,
          bank: widget.bank,
          unitAsset: widget.unitAsset,
        ),
      ),
    );
  }

  /// 补救完成后「再考一次」：回到开始页（或显示还要等多久）。
  void _retake() {
    setState(() {
      _result = null;
      _saved = false;
      _index = 0;
      _answers.clear();
      _boss = null;
      _bossNote = null;
      _prepare();
    });
  }

  String _kpName(String id) {
    for (final p in widget.unit.knowledgePoints) {
      if (p.id == id) return p.name;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.unit.code} 单元验收'),
          leading: LxIconButton(
            tooltip: '返回',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.of(context).pop(_saved),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: _body(context),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_blocked != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_remediationDone && !widget.progress.remediationPending) ...[
                const Text(
                  '补一补已完成！',
                  key: ValueKey<String>('acceptance-remediation-done'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              Text(_blocked!, textAlign: TextAlign.center),
              if (widget.progress.remediationPending) ...[
                const SizedBox(height: 24),
                LxButton.primary(
                  key: const ValueKey<String>('acceptance-remediation'),
                  label: '开始补一补',
                  onPressed: _openRemediation,
                ),
              ] else ...[
                const SizedBox(height: 24),
                LxButton.primary(
                  key: const ValueKey<String>('acceptance-blocked-review'),
                  label: '先去复习',
                  onPressed: _openReview,
                ),
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const ValueKey<String>('acceptance-blocked-back'),
                  label: '返回地图',
                  onPressed: () => Navigator.of(context).pop(_saved),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (!_saved) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('共 ${_paper!.total} 题，每题只做一次，没有时间限制。'),
              const SizedBox(height: 8),
              const Text('达到 90% 即通过验收。'),
              const SizedBox(height: 8),
              Text(
                '今天还可以挑战 ${_remainingToday()} 次（每天最多 $acceptanceDailyLimit 次）',
                key: const ValueKey<String>('acceptance-remaining'),
              ),
              const SizedBox(height: 24),
              LxButton.primary(
                key: const ValueKey<String>('acceptance-start'),
                label: '开始验收',
                onPressed: _start,
              ),
            ],
          ),
        ),
      );
    }
    final result = _result;
    return result == null ? _question(context) : _resultView(context, result);
  }

  Widget _question(BuildContext context) {
    final paper = _paper!;
    final q = paper.questions[_index];
    final picked = _answers[q.id];
    final isLast = _index == paper.total - 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_boss != null) _bossBar(_boss!),
          LessonProgressBar(
            subject: 'english',
            ratio: (_index + 1) / paper.total,
          ),
          const SizedBox(height: 8),
          Text(
            '第 ${_index + 1} / ${paper.total} 题',
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 16),
          Text(q.prompt, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          for (var i = 0; i < q.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceTile(
                key: ValueKey<String>('acceptance-option-$i'),
                subject: 'english',
                label: q.options[i],
                state: picked == i ? ChoiceState.selected : ChoiceState.normal,
                onTap: () => setState(() => _answers[q.id] = i),
              ),
            ),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const ValueKey<String>('acceptance-next'),
            label: isLast ? '提交验收' : '下一题',
            onPressed: picked == null
                ? null
                : () {
                    _hitBoss(q);
                    if (isLast) {
                      _submit();
                    } else {
                      setState(() => _index++);
                    }
                  },
          ),
        ],
      ),
    );
  }

  /// 交卷后逐题显示对错：你选的、正确答案、讲解（做题时不提示对错，按考试处理）。
  Widget _answerReview(BuildContext context, int i, Question q) {
    final picked = _answers[q.id];
    final right = picked == q.answer;
    String opt(int? k) =>
        k == null || k < 0 || k >= q.options.length ? '没有作答' : q.options[k];
    final explanation = q.explanation.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LxCard(
        key: ValueKey<String>('acceptance-review-$i'),
        padding: EdgeInsets.zero,
        color: right ? LxColors.correctBg : LxColors.explainBg,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('第 ${i + 1} 题 ${right ? '✓ 答对' : '✗ 答错'}'),
              const SizedBox(height: 4),
              Text(q.prompt),
              const SizedBox(height: 4),
              Text('你选的：${opt(picked)}'),
              if (!right) Text('正确答案：${opt(q.answer)}'),
              if (!right && explanation.isNotEmpty) Text('讲解：$explanation'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bossBar(BossBattle boss) {
    final health = boss.health;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Boss 第 ${health.phase} 阶段${boss.charging ? '（蓄力中）' : ''}',
            key: const ValueKey<String>('boss-phase'),
          ),
          const SizedBox(height: 4),
          LessonProgressBar(
            key: const ValueKey<String>('boss-health'),
            subject: 'english',
            ratio: health.health / 100,
            showCursor: false,
          ),
          if (boss.isKeyQuestion)
            const Text('关键题：答对即可破盾', key: ValueKey<String>('boss-shield')),
          if (_bossNote != null)
            Text(_bossNote!, key: const ValueKey<String>('boss-note')),
        ],
      ),
    );
  }

  Widget _resultView(BuildContext context, AcceptanceResult result) {
    final theme = Theme.of(context);
    final percent = (result.rate * 100).round();
    final failed = result.failedKnowledgePointIds;
    // 未通过不给星：通过才按正确率给星，未通过只写还差几题。
    final stars = result.passed
        ? settlementStars(result.correct, result.total)
        : 0;
    final needMore =
        (acceptancePassRate * result.total).ceil() - result.correct;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LxCard(
            padding: EdgeInsets.zero,
            color: result.passed ? LxColors.correctBg : LxColors.explainBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Mascot(
                    settlementPose(stars),
                    size: 120,
                    key: const ValueKey<String>('acceptance-mascot'),
                  ),
                  const SizedBox(height: 8),
                  if (result.passed)
                    LxStars(
                      count: stars,
                      size: 36,
                      key: const ValueKey<String>('acceptance-stars'),
                    )
                  else
                  // 补一补完成后不再写「还差几题」，免得和「再考一次」矛盾。
                  if (!_remediationDone)
                    Text(
                      '还差 ${needMore < 1 ? 1 : needMore} 题就通过',
                      key: const ValueKey<String>('acceptance-need-more'),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    result.passed
                        ? '通过验收！'
                        : widget.progress.remediationPending
                        ? '未通过，需要补一补'
                        : _remediationDone
                        ? '补一补完成，可以再考一次'
                        : '这次没通过，休息一会儿再来',
                    key: const ValueKey<String>('acceptance-verdict'),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '得分 ${result.correct} / ${result.total}（$percent%）',
                    key: const ValueKey<String>('acceptance-score'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('逐题对错', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < _paper!.questions.length; i++)
            _answerReview(context, i, _paper!.questions[i]),
          if (!result.passed && failed.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('失分知识点', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final id in failed) Text('· ${_kpName(id)}'),
            const SizedBox(height: 16),
            if (widget.progress.remediationPending)
              LxButton.primary(
                key: const ValueKey<String>('acceptance-remediation'),
                label: '开始补一补',
                onPressed: _openRemediation,
              )
            else if (!_remediationDone)
              const Text(
                '这次没有要补的题，休息一会儿再来挑战验收。',
                key: ValueKey<String>('acceptance-no-remediation'),
              )
            else ...[
              const Text(
                '补一补已完成！',
                key: ValueKey<String>('acceptance-remediation-done'),
              ),
              const SizedBox(height: 8),
              LxButton.primary(
                key: const ValueKey<String>('acceptance-retake'),
                label: '再考一次',
                onPressed: _retake,
              ),
            ],
          ],
          const SizedBox(height: 24),
          // 每页只留一个橙色主按钮：上面已有主按钮（补一补、再考一次）时，返回地图用白底。
          if (!result.passed &&
              (widget.progress.remediationPending ||
                  (_remediationDone && failed.isNotEmpty)))
            LxButton.secondary(
              label: '返回地图',
              onPressed: () => Navigator.of(context).pop(true),
            )
          else
            LxButton.primary(
              label: '返回地图',
              onPressed: () => Navigator.of(context).pop(true),
            ),
        ],
      ),
    );
  }
}
