import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../content/chemistry_guide.dart';
import 'chemistry_result.dart';
import '../content/question.dart';
import '../scoring/chemistry_scoring.dart';
import 'report_entry.dart';

/// 学科内选择题页面（E1、E3 共用）。答对与答错都给出原理解释，不扣分。
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.title,
    required this.questions,
    required this.scoring,
    this.safetyNotice,
    this.experiment = false,
    this.guideOpening,
    this.guideCleared,
    this.onBackToLearn,
    this.twinPool = const [],
    this.scene,
    this.lessonName,
  });

  /// 本课场景图（题卡顶部淡色横幅用）；没有传 null。
  final Widget? scene;

  /// 右栏「本题考的知识点」里的课名；没有就只写 [title]。
  final String? lessonName;

  /// 先学后练（C-IN-12）：不为空时进入学习联动模式——答对自动进下一题并计连击；
  /// 答错直接给讲解与「回到学习」按钮，本组末尾再来一次。为空时保持原行为。
  final Future<void> Function(Question q)? onBackToLearn;

  /// 同点备用题池（C-IN-284）：答错的题回到本组末尾再来时，优先换同知识点、同星级、
  /// 还没出过的另一道题（「回到学习」回来后出 twin，不是原题）；池里找不到才重出原题。
  final List<Question> twinPool;

  final String title;
  final List<Question> questions;
  final ChemistryScoring scoring;

  /// 安全提示：不为空时在每一题（每一步）顶部常驻显示。
  final String? safetyNotice;

  /// 实验类题页才显示「向导提醒」与装置类答错鼓励；普通题页只给题目相关反馈。
  final bool experiment;

  /// 向导（烧杯或氧博士）的开场台词，显示在第一题之前。
  final String? guideOpening;

  /// 向导的通关台词，全部答完后在结果页显示。
  final String? guideCleared;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  int? _selected;
  int _newMasteryCount = 0;
  bool _finished = false;
  int _streak = 0;
  int _wrongRun = 0;
  int _bestStreak = 0;
  late List<Question> _queue = [...widget.questions];
  final Set<String> _retried = {};
  final Set<String> _missedFirst = {};
  final Set<String> _learnedPoints = {};

  /// 再练一组：本组题目重新来一遍（计分照常累计，错题清单与连击重置）。
  void _restart() {
    setState(() {
      _queue = [...widget.questions];
      _index = 0;
      _selected = null;
      _finished = false;
      _streak = 0;
      _wrongRun = 0;
      _bestStreak = 0;
      _newMasteryCount = 0;
      _retried.clear();
      _missedFirst.clear();
      _learnedPoints.clear();
    });
  }

  final GlobalKey _optionsKey = GlobalKey();

  /// 答完后把选项滚到可见：手机上讲解框占下半屏，也能一眼看到自己选的和正确的。
  void _revealOptions() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _optionsKey.currentContext;
      if (!mounted || c == null) return;
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 120),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  /// 学生看的课题名：有课名用课名＋档位，没有就去掉内部编号（如 U1）。
  String get _shownTitle {
    final ln = widget.lessonName;
    final t = widget.title.replaceFirst(RegExp(r'^U\d+\s*'), '');
    if (ln == null) return t;
    final lv = widget.questions.isEmpty ? null : widget.questions.first.level;
    const names = {1: '认识', 2: '应用', 3: '迁移'};
    return lv == null ? ln : '$ln · ${names[lv] ?? ''} $lv★';
  }

  bool get _linked => widget.onBackToLearn != null;
  Question get _current => _queue[_index];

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
      if (correct) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _learnedPoints.add(q.knowledgePointId);
        _wrongRun = 0;
      } else {
        _streak = 0;
        _wrongRun++;
        _missedFirst.add(q.id);
      }
      if (reached) _newMasteryCount++;
    });
    if (_linked && correct) {
      _next();
    } else {
      _revealOptions();
    }
  }

  /// 分类作答：[placed] 为每个说法是否被放进「对的」。全部放对才算答对，
  /// 答错时记为选了第一个放错的说法，沿用原有反馈与计分。
  void _submitClassify(List<bool> placed) {
    final q = _current;
    var pick = q.answerIndex;
    for (var i = 0; i < placed.length; i++) {
      if (placed[i] != (i == q.answerIndex)) {
        pick = i == q.answerIndex ? (i + 1) % placed.length : i;
        break;
      }
    }
    _choose(pick);
  }

  /// 同知识点、同星级、本页还没答过的另一道题；没有就返回 null（重出原题）。
  /// 先从备用题池里找本页队列之外的题；没有，就把队列里排在后面的同点同星级题挪到队尾来当
  /// 这次重做（它本来就要出一次，挪过来不增加总题数）。同星级即同形式（分类、排除按星级区分），
  /// 所以不会连着出同一种题型。
  Question? _twinOf(Question q) {
    final seen = {for (final x in _queue) x.id};
    for (final x in widget.twinPool) {
      if (x.knowledgePointId == q.knowledgePointId &&
          x.level == q.level &&
          !seen.contains(x.id)) {
        return x;
      }
    }
    for (var i = _index + 1; i < _queue.length; i++) {
      final x = _queue[i];
      if (x.id != q.id &&
          x.knowledgePointId == q.knowledgePointId &&
          x.level == q.level &&
          !_retried.contains(x.id)) {
        _queue.removeAt(i);
        return x;
      }
    }
    return null;
  }

  void _next() {
    // 答错的题在离开该题时才排到队尾：当前题的「第 N / M 题」不在讲解页里跳变，
    // 之后总题数按真实题数（原题数 + 重做题数）显示（C-IN-86）。
    final cur = _current;
    if (_linked && _selected != null && !cur.isCorrect(_selected!)) {
      if (_retried.add(cur.id)) _queue.add(_twinOf(cur) ?? cur);
    }
    if (_index + 1 >= _queue.length) {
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
    if (_finished) {
      return LessonScaffold(
        subject: 'chemistry',
        title: _shownTitle,
        report: ChemReportButton(targetId: widget.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: _buildSummary(),
          ),
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: _shownTitle,
      report: ChemReportButton(targetId: widget.title),
      phase: 1,
      step: _index + 1,
      total: _queue.length,
      onClose: () => Navigator.of(context).maybePop(),
      body: _buildPractice(context),
    );
  }

  /// 答题页（共用 [PracticeCardLayout]）：题干与选项在一张卡里；作答前只放鼓励，不提示方法；
  /// 答错后选错的标 ✗、正确的标 ✓，下面写过程（讲解）和「回到学习」；宽屏右栏是本课进度与知识点。
  Widget _buildPractice(BuildContext context) {
    final q = _current;
    final answered = _selected != null;
    final right = answered && _selected == q.answerIndex;
    final wide = practiceIsWide(context);
    final tight = answered && !(_linked && right);
    final base = widget.questions.length;
    final inRetry = _index >= base;
    final done = _index.clamp(0, base);
    final retryNo = inRetry ? _index - base + 1 : 0;
    final streakText = _linked && _streak >= 2
        ? Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '连击 $_streak',
              key: const Key('quiz-streak'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: LxColors.textSecondary,
              ),
            ),
          )
        : null;
    PracticeOptionState optState(int i) {
      if (!answered) return PracticeOptionState.normal;
      if (i == q.answerIndex) return PracticeOptionState.correct;
      if (i == _selected) return PracticeOptionState.wrong;
      return PracticeOptionState.normal;
    }

    Widget options;
    if (q.level == 2 && q.options.length >= 2) {
      // C-IN-81 ⑦：应用档改成分类——把每个说法放进「对的」或「不对」。
      options = _ClassifyOptions(
        key: ValueKey('classify-${q.id}-$_index'),
        options: q.options,
        answerIndex: q.answerIndex,
        selected: _selected,
        answered: answered,
        onSubmit: _submitClassify,
      );
    } else if (q.level == 3 && q.options.length >= 3) {
      // C-IN-81 ⑦：迁移档改成排除法——逐个划掉不对的，剩下的就是答案。
      options = _EliminateOptions(
        key: ValueKey('eliminate-${q.id}-$_index'),
        options: q.options,
        answerIndex: q.answerIndex,
        selected: _selected,
        answered: answered,
        onSubmit: _choose,
      );
    } else {
      options = PracticeOptionGrid(
        children: [
          for (var i = 0; i < q.options.length; i++)
            PracticeOption(
              key: Key('option-$i'),
              subject: 'chemistry',
              label: q.options[i],
              big: wide,
              compact: tight,
              state: optState(i),
              onTap: answered ? null : () => _choose(i),
            ),
        ],
      );
    }

    // 作答前不说方法（先把方法说了等于说了答案）；答错之后才出现开场台词里的方法提示。
    const opening = '慢慢看题，选一个你觉得对的答案。';
    Widget cardOf(double minHeight) => PracticeQuestionCard(
      wide: wide,
      tight: tight,
      minHeight: minHeight,
      onPause: () => Navigator.of(context).maybePop(),
      strip: answered
          ? null
          : PracticeSceneStrip(
              subject: 'chemistry',
              image: widget.scene,
              height: wide ? (answered ? 56 : 96) : (tight ? 36 : 56),
              guide: const Mascot(MascotPose.think),
              opening: Text(
                '向导：$opening',
                key: const Key('guide-opening'),
                maxLines: tight ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tight ? 13 : 15,
                  fontWeight: FontWeight.w600,
                  color: LxColors.text,
                ),
              ),
            ),
      stem: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.experiment) ...[
            Text(
              '向导提醒：$guideSafetyLine',
              key: const Key('guide-safety'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
          ],
          if (widget.safetyNotice != null) ...[
            _SafetyBanner(text: widget.safetyNotice!),
            const SizedBox(height: 8),
          ],
          Text(
            q.prompt,
            key: const Key('prompt'),
            textAlign: wide ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontSize: wide ? (answered ? 26 : 30) : (tight ? 19 : 21),
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: LxColors.text,
            ),
          ),
        ],
      ),
      options: KeyedSubtree(key: _optionsKey, child: options),
    );
    final feedback = answered && !(_linked && right) ? _buildFeedback(q) : null;
    return PracticeCardLayout(
      card: cardOf,
      feedback: feedback,
      tight: tight,
      tightTop: streakText,
      // 页头已经写了「第 N / M 题」，手机上题卡上方不再重复；只在重做或有连击时放一行。
      narrowInfo: retryNo > 0 || streakText != null
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    retryNo > 0 ? '再练 $retryNo 题' : '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: LxColors.textSecondary,
                    ),
                  ),
                ),
                ?streakText,
              ],
            )
          : null,
      sideCards: [
        PracticeSideCard(
          title: '本课进度',
          child: PracticeProgressBody(
            subject: 'chemistry',
            done: done,
            total: base,
            streak: streakText,
            retryNo: retryNo,
          ),
        ),
        PracticeSideCard(
          title: '本题考的知识点',
          child: PracticeKnowledgeBody(
            unitTitle: widget.title.replaceFirst(RegExp(r'^U\d+\s*'), ''),
            lessonName: widget.lessonName,
          ),
        ),
      ],
    );
  }

  /// 讲解框：放在题卡正下方、与题卡同宽；文字过长时只在框内滚动，按钮永远完整可见。
  Widget _buildFeedback(Question q) {
    final right = _selected == q.answerIndex;
    final last = _index + 1 >= _queue.length;
    final narrow = !practiceIsWide(context);
    final maxText = narrow ? MediaQuery.sizeOf(context).height * 0.26 : 220.0;
    final opening = widget.guideOpening ?? guideOpeningLine;
    final next = LxButton.primary(
      key: const Key('quiz-next'),
      label: last ? '查看结果' : '下一题',
      onPressed: _next,
    );
    final back = (_linked && !right)
        ? LxButton.secondary(
            key: const Key('quiz-back-to-learn'),
            expand: false,
            onPressed: () => widget.onBackToLearn!(q),
            label: '回到学习',
          )
        : null;
    final text = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxText),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Mascot(
                  right ? MascotPose.happy : MascotPose.think,
                  size: narrow ? 36 : 52,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        right
                            ? '答对了！'
                            : '再想想。正确答案是：${q.options[q.answerIndex]}',
                        style: TextStyle(
                          fontSize: narrow ? 16 : 18,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text,
                        ),
                      ),
                      Text(
                        q.explanation,
                        style: TextStyle(
                          fontSize: narrow ? 14 : 16,
                          color: LxColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!right) ...[
              const SizedBox(height: 4),
              // 方法提示放在答错之后（作答前不提示）。
              Wrap(
                spacing: 16,
                children: [
                  Text(
                    '向导：$opening',
                    key: const Key('guide-opening'),
                    style: TextStyle(
                      fontSize: narrow ? 13 : 14,
                      color: LxColors.text,
                    ),
                  ),
                  Text(
                    '向导：${widget.experiment ? guideWrongLine : '看看上面的解释，找到这道题的关键，下次就能答对。'}',
                    key: const Key('guide-wrong'),
                    style: TextStyle(
                      fontSize: narrow ? 13 : 14,
                      color: LxColors.text,
                    ),
                  ),
                ],
              ),
            ],
            if (_linked && !right && _wrongRun >= 2)
              const Text(
                '连续两题没答对，先回到学习看一遍再练，不扣分。',
                key: Key('quiz-step-down-hint'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
          ],
        ),
      ),
    );
    return Container(
      key: const Key('quiz-feedback'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: right ? LxColors.correctBg : LxColors.explainBg,
        borderRadius: BorderRadius.circular(LxTheme.cardRadius),
      ),
      child: narrow
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text,
                const SizedBox(height: 8),
                if (back != null)
                  Row(
                    children: [
                      Expanded(child: back),
                      const SizedBox(width: 8),
                      Expanded(child: next),
                    ],
                  )
                else
                  next,
              ],
            )
          // 电脑：按钮放在讲解右边，不另占一行，矮屏（1280×800）也完整露出。
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: text),
                const SizedBox(width: 16),
                SizedBox(
                  width: 200,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (back != null) ...[back, const SizedBox(height: 8)],
                      next,
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSummary() {
    // 星级随首次正确率：错题回收再答对不算首次答对，总数按原题数。
    final total = widget.questions.length;
    final missed = _missedFirst.length;
    return ChemistryResult(
      correct: total - missed,
      total: total,
      learnedCount: _linked ? _learnedPoints.length : _newMasteryCount,
      extraLine: _linked
          ? '本次学会了：${_learnedPoints.length} 个知识点，最高连击 $_bestStreak'
          : null,
      guideLine: widget.guideCleared ?? guideClearedLine,
      // 只列首次答错的题和对应讲解；做对的不列。
      learned: [
        for (final it in learnedFromQuestions(
          _queue.where((q) => _missedFirst.contains(q.id)),
        ))
          SettlementLearnedItem(
            title: '错题：${it.title}',
            explanation: it.explanation,
          ),
      ],
      reviewLabel: widget.lessonName == null
          ? null
          : '还要再练：${widget.lessonName}',
      onReplay: _restart,
    );
  }
}

/// 应用档的判断玩法：这题只有一个说法是对的，直接点那个说法的「对的」，一次操作就提交
/// （C-IN-120 ⑤：不再逐条放「对的/不对」再确认）。
class _ClassifyOptions extends StatelessWidget {
  const _ClassifyOptions({
    super.key,
    required this.options,
    required this.answerIndex,
    required this.selected,
    required this.answered,
    required this.onSubmit,
  });

  final List<String> options;
  final int answerIndex;
  final int? selected;
  final bool answered;
  final void Function(List<bool> placed) onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '判断：只有一个说法是对的，点它的「对的」就提交。',
          key: Key('classify-hint'),
          style: TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxCard(
              key: Key('classify-card-$i'),
              color: answered && i == answerIndex
                  ? LxColors.correctBg
                  : (answered && i == selected
                        ? const Color(0xFFFFEDED)
                        : Colors.white),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      options[i],
                      style: const TextStyle(
                        fontSize: 18,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  if (answered && i == answerIndex)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text(
                        '✓',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: LxColors.correct,
                        ),
                      ),
                    )
                  else if (answered && i == selected)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text(
                        '✗',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFD64545),
                        ),
                      ),
                    ),
                  LxButton.secondary(
                    key: Key('classify-yes-$i'),
                    label: '对的',
                    expand: false,
                    onPressed: answered
                        ? null
                        : () => onSubmit([
                            for (var j = 0; j < options.length; j++) j == i,
                          ]),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 迁移档的排除法玩法：点说法把它划掉，只剩一个时点「确认」，剩下的就是你的答案。
class _EliminateOptions extends StatefulWidget {
  const _EliminateOptions({
    super.key,
    required this.options,
    required this.answerIndex,
    required this.selected,
    required this.answered,
    required this.onSubmit,
  });

  final List<String> options;
  final int answerIndex;
  final int? selected;
  final bool answered;
  final void Function(int option) onSubmit;

  @override
  State<_EliminateOptions> createState() => _EliminateOptionsState();
}

class _EliminateOptionsState extends State<_EliminateOptions> {
  late final List<bool> _out = List.filled(widget.options.length, false);

  int get _left => _out.where((e) => !e).length;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '排除法：点一下划掉你认为不对的说法，只剩一个时点「确认」。再点一次可以恢复。',
          key: Key('eliminate-hint'),
          style: TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: Key('eliminate-card-$i'),
              onTap: widget.answered
                  ? null
                  : () => setState(() => _out[i] = !_out[i]),
              child: LxCard(
                color: widget.answered && i == widget.answerIndex
                    ? LxColors.correctBg
                    : (widget.answered && i == widget.selected
                          ? const Color(0xFFFFEDED)
                          : (_out[i] ? LxColors.explainBg : Colors.white)),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.options[i],
                        style: TextStyle(
                          fontSize: 18,
                          color: LxColors.text,
                          decoration: _out[i]
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (widget.answered && i == widget.answerIndex)
                      const Text(
                        '✓',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: LxColors.correct,
                        ),
                      )
                    else if (widget.answered && i == widget.selected)
                      const Text(
                        '✗',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFD64545),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (!widget.answered)
          LxButton.primary(
            key: const Key('eliminate-submit'),
            label: '确认',
            onPressed: _left == 1
                ? () => widget.onSubmit(_out.indexOf(false))
                : null,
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
    return LxCard(
      key: const Key('safety-notice'),
      color: LxColors.explainBg,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: LxColors.brandEdge),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '安全提示：$text',
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
