import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackend, StoryFilmBackendFactory;

import 'package:shared/widgets/widgets.dart'
    show
        LessonScaffold,
        GameSubmitButton,
        LxButton,
        LxCard,
        LxColors,
        LxEmptyState,
        LxTheme,
        Mascot,
        MascotPose,
        ProgressRing,
        SceneAssets,
        StageCard;

import '../data/after_class_items.dart';
import '../data/textbook_point_items.dart' show TextbookPointItem;
import '../data/char_voice.dart';
import '../domain/lesson_learn.dart';
import '../domain/option_shuffle.dart';
import 'char_card_view.dart';
import 'lesson_art.dart';
import '../feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

/// CH-66-b：每课「学习关」。一屏只做一件事，可上一屏、下一屏、跳过；
/// 小检查答错重放对应屏，第二次答错也放行（不卡人）；末屏为本课要点，点「完成」才算学完。
class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    required this.lesson,
    required this.onComplete,
    this.startScreen = 0,
    this.onSpeak,
    this.explain,
    this.backendFactory,
    this.cardQuiz,
    this.cardClaimed = false,
    this.onClaimCard,
    this.unitTitle,
    this.unitLessons = const [],
  });

  /// 宽屏右栏的「本单元课表」：单元名与各课（课名、是否本课、是否已学）；为空不显示课表。
  final String? unitTitle;
  final List<({String label, bool current, bool learned})> unitLessons;

  /// CH-201：本课课后题（要点卡的来源）；末屏答对其中一题才领本课要点卡。为空则末屏不出题。
  final AfterClassLesson? cardQuiz;

  /// 本课要点卡是否已领过。
  final bool cardClaimed;

  /// 答对后回调一次，由入口写 `lesson<N>.card`。
  final VoidCallback? onClaimCard;

  /// CH-88：本课讲解（共通讲解播放器）；为空时不显示讲解块。缺片时播放器自动显示文字讲解。
  final ExplainLesson? explain;

  /// 讲解成片的播放后端工厂；缺省不播片（打开失败即走文字讲解兜底）。
  final StoryFilmBackendFactory? backendFactory;

  /// CH-73：生字卡喇叭；没有读音资源时为空，喇叭置灰。
  final void Function(String char)? onSpeak;

  final LessonLearn lesson;

  /// 起始屏序（0 起）；练习答错「回到学习」时跳到对应屏。
  final int startScreen;

  /// 学完（到本课要点点「完成」）时回调一次，由入口写 `lesson<N>.learn`。
  final VoidCallback onComplete;

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _i = widget.startScreen.clamp(0, widget.lesson.screens.length);

  /// 宽屏舞台内容的滚动（内容偶尔比舞台高，如讲解文字；常显滚动条提示还有内容）。
  final _wideScroll = ScrollController();

  @override
  void dispose() {
    _wideScroll.dispose();
    super.dispose();
  }

  int? _chosen;
  int? _tapped;
  int _wrong = 0;
  bool _done = false;
  late bool _claimed = widget.cardClaimed;
  bool _justClaimed = false;
  int _quizTry = 0;
  int? _quizWrongIdx;

  /// CH-201：本课领卡用的课后题（取第一道选择题）。
  TextbookPointItem? get _quizItem {
    final q = widget.cardQuiz;
    if (q == null) return null;
    for (final i in q.group.items) {
      if (i.options.length >= 2 && i.answer != null) return i;
    }
    return null;
  }

  void _quizAnswer(String picked, String answer) {
    if (picked == answer) {
      setState(() {
        _claimed = true;
        _justClaimed = true;
        _quizWrongIdx = null;
      });
      widget.onClaimCard?.call();
    } else {
      setState(() {
        _quizTry++;
        _quizWrongIdx = _quizTry;
      });
    }
  }

  List<Widget> _cardQuizBody() {
    final item = _quizItem;
    final lessonCards = widget.cardQuiz?.cards ?? const <AfterClassCard>[];
    if (item == null) return const [];
    if (_claimed) {
      return [
        const SizedBox(height: 16),
        Container(
          key: ValueKey(_justClaimed ? 'card-got' : 'card-have'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LxColors.correctBg,
            border: Border.all(color: LxColors.correct, width: 2),
            borderRadius: BorderRadius.circular(LxTheme.cardRadius),
          ),
          child: Row(
            children: [
              const Icon(Icons.military_tech, color: LxColors.correct),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _justClaimed ? '得到一张要点卡！已放进知识卡册。' : '本课要点卡已在知识卡册里。',
                  style: const TextStyle(fontSize: 16, color: LxColors.text),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    final sh = shuffleOptions(
      'card-quiz-${item.id}',
      item.options,
      item.options.indexOf(item.answer!),
    );
    return [
      const SizedBox(height: 16),
      const Text(
        '答对这道课后题，领本课要点卡',
        key: ValueKey('card-quiz-title'),
        style: TextStyle(fontSize: 16, color: LxColors.text),
      ),
      const SizedBox(height: 8),
      Text(
        item.question,
        key: const ValueKey('card-quiz-q'),
        style: const TextStyle(fontSize: 18, color: LxColors.text),
      ),
      const SizedBox(height: 8),
      for (var k = 0; k < sh.options.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LxButton.secondary(
            key: ValueKey('card-quiz-option-$k'),
            label: sh.options[k],
            onPressed: () => _quizAnswer(sh.options[k], item.answer!),
          ),
        ),
      if (_quizWrongIdx != null) ...[
        const Text(
          '再想一想，看看这一课的方法，再选一次（不扣星，不扣卡）：',
          key: ValueKey('card-quiz-wrong'),
          style: TextStyle(color: LxColors.text),
        ),
        for (final c in lessonCards)
          Text(
            '• ${c.point}：${c.method}',
            style: const TextStyle(color: LxColors.text),
          ),
      ],
    ];
  }

  int get _count => widget.lesson.screens.length + 1; // 末屏为本课要点
  bool get _isSummary => _i == _count - 1;

  void _go(int i) => setState(() {
    if (_wideScroll.hasClients) _wideScroll.jumpTo(0);
    _i = i.clamp(0, _count - 1);
    _chosen = null;
    _tapped = null;
    _wrong = 0;
  });

  void _finish() {
    if (!_done) {
      _done = true;
      widget.onComplete();
    }
    Navigator.of(context).maybePop();
  }

  void _answer(LearnScreen s, int idx) {
    final back = checkReplayTarget(s, idx, _i);
    setState(() {
      _chosen = idx;
      if (back != null) _wrong++;
    });
  }

  static const _typeLabels = {
    'intro': '开场',
    'char': '认字',
    'word': '学词',
    'skill': '本领',
    'check': '小检查',
  };

  String _screenLabel(int k) => k == _count - 1
      ? '本课要点'
      : (_typeLabels[widget.lesson.screens[k].type] ?? '学一学');

  Widget _speakerRow(LearnScreen s) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      key: const ValueKey('learn-speaker'),
      tooltip: '朗读',
      icon: const Icon(Icons.volume_up),
      onPressed: widget.onSpeak == null || s.speak.isEmpty
          ? null
          : () => _speakAll(s.speak),
    ),
  );

  /// 场景舞台：小雅（开场与要点屏笑脸，其余讲解）+ 并排的气泡（本屏文字），下面是内容。
  /// 气泡与角色并排，不盖图；窄屏随内容增高（外层可滑），宽屏占满剩余高度。
  Widget _stage({required bool wide, required bool compact}) {
    final happy = _i == 0 || _isSummary;
    final s = _isSummary ? null : widget.lesson.screens[_i];
    return StageCard(
      key: const ValueKey('learn-stage'),
      bubble: s?.text ?? '看看这一课你学会了什么',
      bubbleBeside: true,
      characterSize: wide ? 96 : (compact ? 44 : 72),
      bubbleFontSize: compact ? 16 : 18,
      colors: const [Color(0xFFFFF1DC), Color(0xFFFFE3BC)],
      scene:
          SceneAssets.character(
            happy ? 'zh_xiaoya_happy' : 'zh_xiaoya_explain',
          ) ??
          const Mascot(MascotPose.think),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: wide
          ? Scrollbar(
              controller: _wideScroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _wideScroll,
                child: _body(wide: wide),
              ),
            )
          : _body(wide: wide, compact: compact),
    );
  }

  Widget _body({bool wide = false, bool compact = false}) {
    if (_isSummary) {
      return Column(
        key: const ValueKey('learn-summary'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '本课要点',
            style: TextStyle(fontSize: 20, color: LxColors.text),
          ),
          const SizedBox(height: 12),
          for (final p in widget.lesson.keyPoints)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '• $p',
                style: const TextStyle(fontSize: 16, color: LxColors.text),
              ),
            ),
          ..._cardQuizBody(),
        ],
      );
    }
    final s = widget.lesson.screens[_i];
    return Column(
      key: ValueKey('learn-screen-$_i'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _speakerRow(s),
        if (_i == 0 && wide && widget.explain != null)
          // 宽屏：配图在左、讲解在右并排，题、图、讲解、按钮同屏不滚动。
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Center(
                    child: LessonArt(
                      key: const ValueKey('learn-art'),
                      lesson: widget.lesson.lesson,
                      height: 160,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 6,
                  child: Container(
                    key: const ValueKey('learn-explain'),
                    child: ExplainPlayer(
                      lesson: widget.explain!,
                      backendFactory: widget.backendFactory ?? _noBackend,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          if (_i == 0) ...[
            Center(
              child: LessonArt(
                key: const ValueKey('learn-art'),
                lesson: widget.lesson.lesson,
                height: wide ? 160 : (compact ? 96 : 120),
              ),
            ),
            const SizedBox(height: 12),
            // 宽屏目标放右栏，主区不重复。
            if (!wide && widget.lesson.goal != null) ...[
              Text(
                widget.lesson.goal!,
                key: const ValueKey('learn-goal'),
                style: const TextStyle(fontSize: 16, color: LxColors.text),
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (_i == 0 && widget.explain != null)
            Container(
              key: const ValueKey('learn-explain'),
              margin: const EdgeInsets.only(bottom: 12),
              child: ExplainPlayer(
                lesson: widget.explain!,
                backendFactory: widget.backendFactory ?? _noBackend,
              ),
            ),
        ],
        ..._visual(s),
        if (widget.lesson.cardsFor(s).isNotEmpty) ...[
          const SizedBox(height: 12),
          CharCardPager(
            key: ValueKey('learn-cards-$_i'),
            cards: widget.lesson.cardsFor(s),
            onSpeak: widget.onSpeak,
            hint: s.hint,
          ),
        ] else if (s.chars.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final c in s.chars)
                Text(
                  c,
                  style: const TextStyle(fontSize: 36, color: LxColors.text),
                ),
            ],
          ),
        ],
        if (s.hint != null && widget.lesson.cardsFor(s).isEmpty) ...[
          const SizedBox(height: 12),
          Text(
            s.hint!,
            style: const TextStyle(fontSize: 15, color: LxColors.text),
          ),
        ],
        if (s.isCheck) ..._checkBody(s),
      ],
    );
  }

  /// 宽屏右栏：本课目标、本课路线（当前屏高亮）、本单元课表。
  Widget _sidePanel() {
    final color = LxColors.subjectColor('chinese');
    final goal = widget.lesson.goal;
    final lessons = widget.unitLessons;
    final done = lessons.where((l) => l.learned).length;
    return Column(
      key: const ValueKey('learn-side'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (goal != null && goal.trim().isNotEmpty) ...[
          Container(
            key: const ValueKey('learn-goal-side'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LxColors.subjectGradient('chinese'),
              borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '本课学习目标',
                  style: TextStyle(fontSize: 14, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  goal,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        LxCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '这一课怎么学',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  Text(
                    '共 $_count 屏',
                    style: const TextStyle(
                      fontSize: 14,
                      color: LxColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var k = 0; k < _count; k++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: k == _i
                            ? color
                            : (k < _i
                                  ? LxColors.subjectTint('chinese')
                                  : const Color(0xFFEEF1F8)),
                      ),
                      child: Text(
                        '${k + 1} ${_screenLabel(k)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: k == _i
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: k == _i ? Colors.white : LxColors.text,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (lessons.isNotEmpty) ...[
          const SizedBox(height: 14),
          LxCard(
            key: const ValueKey('learn-unit-table'),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProgressRing(
                      done: done,
                      total: lessons.length,
                      size: 44,
                      color: color,
                      trackColor: LxColors.subjectTint('chinese'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${widget.unitTitle ?? '本单元'} · ${lessons.length} 课',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final l in lessons)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          l.current
                              ? Icons.play_circle_fill_rounded
                              : (l.learned
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined),
                          size: 20,
                          color: l.current || l.learned
                              ? color
                              : LxColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: l.current
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// 逐字播放读音（间隔稍长，避免后一个打断前一个）。
  Future<void> _speakAll(List<String> chars) async {
    final f = widget.onSpeak;
    if (f == null) return;
    for (final c in chars) {
      if (!mounted) return;
      final card = widget.lesson.charCards[c];
      if (card != null) CharVoice.rememberReading(c, card.pinyin);
      f(c);
      await Future<void>.delayed(const Duration(milliseconds: 900));
    }
  }

  /// CH-160：非首屏的配图；tap 演示为点词语看提示并朗读。
  List<Widget> _visual(LearnScreen s) {
    final v = s.visual;
    if (v == null) return const [];
    if (v.kind == 'art' && _i != 0) {
      return [
        const SizedBox(height: 12),
        Center(
          child: LessonArt(
            key: ValueKey('learn-visual-art-$_i'),
            lesson: widget.lesson.lesson,
            height: 96,
          ),
        ),
      ];
    }
    if (v.kind == 'tap' && v.items.isNotEmpty) {
      final sel = _tapped != null && _tapped! < v.items.length
          ? v.items[_tapped!]
          : null;
      return [
        const SizedBox(height: 12),
        if (v.prompt.isNotEmpty)
          Text(
            v.prompt,
            key: const ValueKey('learn-demo-prompt'),
            style: const TextStyle(fontSize: 15, color: LxColors.textSecondary),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var k = 0; k < v.items.length; k++)
              ChoiceChip(
                key: ValueKey('learn-demo-$k'),
                label: Text(
                  v.items[k].label,
                  style: const TextStyle(fontSize: 22),
                ),
                selected: _tapped == k,
                onSelected: (_) {
                  setState(() => _tapped = k);
                  _speakAll(
                    v.items[k].say.runes.map(String.fromCharCode).toList(),
                  );
                },
              ),
          ],
        ),
        if (sel != null) ...[
          const SizedBox(height: 8),
          Text(
            sel.note,
            key: const ValueKey('learn-demo-note'),
            style: const TextStyle(fontSize: 16, color: LxColors.text),
          ),
        ],
      ];
    }
    return const [];
  }

  List<Widget> _checkBody(LearnScreen s) {
    final back = _chosen == null ? null : checkReplayTarget(s, _chosen!, _i);
    return [
      const SizedBox(height: 12),
      for (var k = 0; k < s.options.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LxButton.secondary(
            key: ValueKey('learn-option-$k'),
            label: s.options[k],
            onPressed: _chosen == s.answerIndex ? null : () => _answer(s, k),
          ),
        ),
      if (_chosen != null && back == null)
        const Text(
          '答对了！',
          key: ValueKey('learn-check-right'),
          style: TextStyle(color: LxColors.correct),
        ),
      if (back != null) ...[
        Text(
          _wrong >= 2 ? '没关系，我们继续往下学。' : '再看一看前面的内容，再试一次。',
          key: const ValueKey('learn-check-wrong'),
          style: const TextStyle(color: LxColors.text),
        ),
        if (_wrong < 2)
          GameSubmitButton(
            key: const ValueKey('learn-replay'),
            label: '回去再看一看',
            onPressed: () => _go(back),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // CH-88：宽屏版心（居中、放大）由共通 LessonScaffold 的 LxContentFrame（S-65-a）提供。
    return LessonScaffold(
      subject: 'chinese',
      title: widget.lesson.title,
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      step: _i + 1,
      total: _count,
      stepUnit: '屏',
      onClose: () => Navigator.maybeOf(context)?.maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 进度只在页头显示一处；末屏就是要点，不再显示「跳到要点」。
            if (!_isSummary)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const ValueKey('learn-skip'),
                  onPressed: () => _go(_count - 1),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(64, 44),
                    foregroundColor: LxColors.textSecondary,
                  ),
                  child: const Text('跳到要点'),
                ),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  // 宽屏：左舞台（题、图、选项同屏，不整页滚动）+ 右栏（目标、路线、课表）。
                  if (c.maxWidth >= 960) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 7,
                          child: KeyedSubtree(
                            key: ValueKey('learn-scroll-$_i'),
                            child: _stage(wide: true, compact: false),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(child: _sidePanel()),
                        ),
                      ],
                    );
                  }
                  return _ScrollWithMoreHint(
                    key: ValueKey('learn-scroll-$_i'),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: _stage(wide: false, compact: c.maxHeight < 470),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(
                  children: [
                    Expanded(
                      child: _LearnNavButton(
                        key: const ValueKey('learn-prev'),
                        label: '上一屏',
                        secondary: true,
                        onPressed: _i == 0 ? null : () => _go(_i - 1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _isSummary
                          ? _LearnNavButton(
                              key: const ValueKey('learn-finish'),
                              label: '完成',
                              onPressed: _finish,
                            )
                          : _LearnNavButton(
                              key: const ValueKey('learn-next'),
                              label: '下一屏',
                              onPressed: () => _go(_i + 1),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CH-220：内容比屏高时（窄屏、小屏常见），在底栏上方提示「往下滑，还有」，
/// 滑到底后提示消失，避免最后一个选项、进度条被底栏盖住一半而不知道还能滑。
class _ScrollWithMoreHint extends StatefulWidget {
  const _ScrollWithMoreHint({super.key, required this.child});

  final Widget child;

  @override
  State<_ScrollWithMoreHint> createState() => _ScrollWithMoreHintState();
}

class _ScrollWithMoreHintState extends State<_ScrollWithMoreHint> {
  static const _bottomGap = 24.0;
  final _controller = ScrollController();
  bool _more = false;

  void _check() {
    if (!mounted || !_controller.hasClients) return;
    final p = _controller.position;
    // 底部留白 24 本身算在可滑距离里，不算「还有内容」，所以门槛是 留白 + 8。
    final more = p.maxScrollExtent - p.pixels > _bottomGap + 8;
    if (more != _more) setState(() => _more = more);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (_) {
            _check();
            return false;
          },
          child: SingleChildScrollView(
            controller: _controller,
            // 底部留白：滑到底时最后一项完整露出，不贴着底栏。
            padding: const EdgeInsets.only(bottom: _bottomGap),
            child: widget.child,
          ),
        ),
        if (_more)
          const Positioned(
            key: ValueKey('learn-more-hint'),
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xF2FFFFFF),
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    child: Text(
                      '↓ 往下滑，还有',
                      style: TextStyle(color: LxColors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// CH-143：底部三按钮窄屏也一行（压小内边距、字过宽时整体缩小）。
class _LearnNavButton extends StatelessWidget {
  const _LearnNavButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 次要样式：白底描边（上一屏）；主按钮只有一个（下一屏/完成）。
  final bool secondary;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: secondary ? Colors.white : GameSubmitButton.background,
      foregroundColor: secondary ? LxColors.text : GameSubmitButton.foreground,
      side: secondary
          ? const BorderSide(color: Color(0xFFD9DCE5), width: 2)
          : null,
      disabledBackgroundColor: secondary
          ? Colors.white
          : const Color(0xFFD9DCE5),
      disabledForegroundColor: LxColors.textSecondary,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      textStyle: const TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, softWrap: false),
    ),
  );
}

StoryFilmBackend _noBackend() => throw UnsupportedError('no backend');

/// 知识卡册（CH-201）：每课一张要点卡，学页末屏答对本课课后题才领；
/// 已领的卡与未领的空槽并排，顶部显示「还差几张」。
class KnowledgeCardBookPage extends StatelessWidget {
  const KnowledgeCardBookPage({
    super.key,
    required this.lessons,
    required this.claimed,
    this.cardFor,
  });

  final List<LessonLearn> lessons;

  /// 某课的要点卡是否已领。
  final bool Function(int lesson) claimed;

  /// 某课的卡内容（课后题要点）；为空或无数据时退回本课要点。
  final AfterClassLesson? Function(int lesson)? cardFor;

  @override
  Widget build(BuildContext context) {
    final got = [
      for (final l in lessons)
        if (claimed(l.lesson)) l,
    ];
    final left = lessons.length - got.length;
    return LessonScaffold(
      subject: 'chinese',
      title: '知识卡册',
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      onClose: () => Navigator.maybeOf(context)?.maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (got.isEmpty)
            const LxEmptyState(
              key: ValueKey('cards-empty'),
              message: '在一课「学」的最后一屏，答对一道课后题，就能领到这一课的要点卡',
            )
          else if (left == 0)
            const LxCard(
              key: ValueKey('cards-badge'),
              child: Row(
                children: [
                  Icon(Icons.military_tech, color: LxColors.brandStart),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '本单元知识卡集齐啦！',
                      style: TextStyle(fontSize: 16, color: LxColors.text),
                    ),
                  ),
                ],
              ),
            ),
          if (left > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '已领 ${got.length} 张，还差 $left 张',
                key: const ValueKey('cards-left'),
                style: const TextStyle(fontSize: 16, color: LxColors.text),
              ),
            ),
          for (final l in lessons)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: claimed(l.lesson)
                  ? _card(l, cardFor?.call(l.lesson))
                  : LxCard(
                      key: ValueKey('card-locked-${l.lesson}'),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            color: LxColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${l.title}：学完后答对一道课后题领卡',
                              style: const TextStyle(
                                color: LxColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _card(LessonLearn l, AfterClassLesson? a) {
    final lines = a != null && a.cards.isNotEmpty
        ? [for (final c in a.cards) '${c.point}：${c.method}']
        : l.keyPoints;
    return LxCard(
      key: ValueKey('card-${l.lesson}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.title,
            style: const TextStyle(fontSize: 18, color: LxColors.text),
          ),
          for (final p in lines)
            Text('• $p', style: const TextStyle(color: LxColors.text)),
        ],
      ),
    );
  }
}

/// CH-66-b：练习页外壳，顶部右侧保留「先去学」入口（已学、未学、全部解锁都显示）。
class PracticeLearnShell extends StatelessWidget {
  const PracticeLearnShell({
    super.key,
    required this.child,
    required this.onLearn,
    this.onLearnKind,
  });

  final Widget child;
  final VoidCallback onLearn;

  /// 答错「回到学习」：按题型（char/word/skill）跳到学习关对应屏。
  final void Function(String kind)? onLearnKind;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PracticeLearnScope(onLearnKind: onLearnKind, child: child),
        // 放进标题栏右侧 48 px 的空位，宽屏跟着 1040 版心：原来是 96 px 宽的大按钮贴在整个窗口右上角，
        // 手机上盖住「报告问题」旗标和标题，宽屏上离内容栏很远。
        Positioned(
          top: MediaQuery.of(context).padding.top,
          left: 0,
          right: 0,
          height: kToolbarHeight,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 48,
                    height: 36,
                    child: FilledButton(
                      key: const ValueKey('practice-go-learn'),
                      onPressed: onLearn,
                      style: FilledButton.styleFrom(
                        backgroundColor: GameSubmitButton.background,
                        foregroundColor: GameSubmitButton.foreground,
                        minimumSize: const Size(48, 36),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('先去学'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 练习页答错时「回到学习」的入口作用域（设计第 3 节：字音题、部首题回字屏，词语题回词屏，句子题回本领屏）。
class PracticeLearnScope extends InheritedWidget {
  const PracticeLearnScope({
    super.key,
    required this.onLearnKind,
    required super.child,
  });

  final void Function(String kind)? onLearnKind;

  static void Function(String kind)? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PracticeLearnScope>()
      ?.onLearnKind;

  @override
  bool updateShouldNotify(PracticeLearnScope old) =>
      old.onLearnKind != onLearnKind;
}

/// 答错讲解里的「回到学习」；没有学习数据（作用域为空）时不显示。
class BackToLearnButton extends StatelessWidget {
  const BackToLearnButton({super.key, required this.kind});

  /// char | word | skill，对应学习屏类型。
  final String kind;

  @override
  Widget build(BuildContext context) {
    final go = PracticeLearnScope.maybeOf(context);
    if (go == null) return const SizedBox.shrink();
    return GameSubmitButton(
      key: const ValueKey('back-to-learn'),
      label: '回到学习',
      onPressed: () => go(kind),
    );
  }
}

/// 学习关中第一块指定类型的屏序；找不到回 0。
int learnScreenIndexFor(LessonLearn l, String kind) {
  final i = l.screens.indexWhere((s) => s.type == kind);
  return i < 0 ? 0 : i;
}
