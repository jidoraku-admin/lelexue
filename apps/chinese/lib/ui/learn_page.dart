import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackend, StoryFilmBackendFactory;

import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxButton, LxCard, LxColors, LxEmptyState;

import '../domain/lesson_learn.dart';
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
  });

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
  int? _chosen;
  int _wrong = 0;
  bool _done = false;

  int get _count => widget.lesson.screens.length + 1; // 末屏为本课要点
  bool get _isSummary => _i == _count - 1;

  void _go(int i) => setState(() {
    _i = i.clamp(0, _count - 1);
    _chosen = null;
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

  Widget _body() {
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
        ],
      );
    }
    final s = widget.lesson.screens[_i];
    return Column(
      key: ValueKey('learn-screen-$_i'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_i == 0) ...[
          Center(
            child: LessonArt(
              key: const ValueKey('learn-art'),
              lesson: widget.lesson.lesson,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.lesson.goal != null) ...[
            Text(
              widget.lesson.goal!,
              key: const ValueKey('learn-goal'),
              style: const TextStyle(fontSize: 16, color: LxColors.text),
            ),
            const SizedBox(height: 12),
          ],
        ],
        if (_i == 0 && widget.explain != null) ...[
          Container(
            key: const ValueKey('learn-explain'),
            margin: const EdgeInsets.only(bottom: 12),
            child: ExplainPlayer(
              lesson: widget.explain!,
              backendFactory: widget.backendFactory ?? _noBackend,
            ),
          ),
        ],
        Text(
          s.text,
          style: const TextStyle(fontSize: 18, color: LxColors.text),
        ),
        if (widget.lesson.cardsFor(s).isNotEmpty) ...[
          const SizedBox(height: 12),
          CharCardPager(
            key: ValueKey('learn-cards-$_i'),
            cards: widget.lesson.cardsFor(s),
            onSpeak: widget.onSpeak,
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
        if (s.hint != null) ...[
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
          LxButton.secondary(
            key: const ValueKey('learn-replay'),
            label: '回去再看一看',
            expand: false,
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
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      title: widget.lesson.title,
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      step: _i + 1,
      total: _count,
      onClose: () => Navigator.maybeOf(context)?.maybePop(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_i + 1} / $_count',
              key: const ValueKey('learn-progress'),
              style: const TextStyle(color: LxColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Expanded(
              // CH-91：内容不足一屏时垂直居中，下半屏不留整块空白。
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: Center(child: _body()),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Flexible(
                  child: LxButton.secondary(
                    key: const ValueKey('learn-prev'),
                    label: '上一屏',
                    expand: false,
                    onPressed: _i == 0 ? null : () => _go(_i - 1),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: LxButton.secondary(
                    key: const ValueKey('learn-skip'),
                    label: '跳到要点',
                    expand: false,
                    onPressed: () => _go(_count - 1),
                  ),
                ),
                const Spacer(),
                if (_isSummary)
                  LxButton.primary(
                    key: const ValueKey('learn-finish'),
                    label: '完成',
                    expand: false,
                    onPressed: _finish,
                  )
                else
                  LxButton.primary(
                    key: const ValueKey('learn-next'),
                    label: '下一屏',
                    expand: false,
                    onPressed: () => _go(_i + 1),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

StoryFilmBackend _noBackend() => throw UnsupportedError('no backend');

/// 知识卡册：每个已学完的课一张要点卡。
class KnowledgeCardBookPage extends StatelessWidget {
  const KnowledgeCardBookPage({
    super.key,
    required this.lessons,
    required this.learned,
  });

  final List<LessonLearn> lessons;
  final bool Function(int lesson) learned;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final l in lessons)
        if (learned(l.lesson)) l,
    ];
    return LessonScaffold(
      subject: 'chinese',
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      title: '知识卡册',
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      onClose: () => Navigator.maybeOf(context)?.maybePop(),
      body: cards.isEmpty
          ? const LxEmptyState(
              key: ValueKey('cards-empty'),
              message: '学完一课就能收到一张要点卡',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 集齐本单元全部课的卡：展示徽记（只展示，不改单元解锁口径）。
                if (cards.length == lessons.length)
                  const LxCard(
                    key: ValueKey('cards-badge'),
                    child: Row(
                      children: [
                        Icon(Icons.military_tech, color: LxColors.brandStart),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '本单元知识卡集齐啦！',
                            style: TextStyle(
                              fontSize: 16,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final l in cards)
                  LxCard(
                    key: ValueKey('card-${l.lesson}'),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.title,
                          style: const TextStyle(
                            fontSize: 18,
                            color: LxColors.text,
                          ),
                        ),
                        for (final p in l.keyPoints)
                          Text(
                            '• $p',
                            style: const TextStyle(color: LxColors.text),
                          ),
                      ],
                    ),
                  ),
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
        Positioned(
          top: MediaQuery.of(context).padding.top,
          right: 4,
          height: kToolbarHeight,
          child: Center(
            child: LxButton.secondary(
              key: const ValueKey('practice-go-learn'),
              label: '先去学',
              expand: false,
              onPressed: onLearn,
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
    return LxButton.secondary(
      key: const ValueKey('back-to-learn'),
      label: '回到学习',
      expand: false,
      onPressed: () => go(kind),
    );
  }
}

/// 学习关中第一块指定类型的屏序；找不到回 0。
int learnScreenIndexFor(LessonLearn l, String kind) {
  final i = l.screens.indexWhere((s) => s.type == kind);
  return i < 0 ? 0 : i;
}
