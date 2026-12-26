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
        LxTheme;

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
  int? _tapped;
  int _wrong = 0;
  bool _done = false;

  int get _count => widget.lesson.screens.length + 1; // 末屏为本课要点
  bool get _isSummary => _i == _count - 1;

  void _go(int i) => setState(() {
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                s.text,
                style: const TextStyle(fontSize: 18, color: LxColors.text),
              ),
            ),
            IconButton(
              key: const ValueKey('learn-speaker'),
              tooltip: '朗读',
              icon: const Icon(Icons.volume_up),
              onPressed: widget.onSpeak == null || s.speak.isEmpty
                  ? null
                  : () => _speakAll(s.speak),
            ),
          ],
        ),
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

  /// 逐字播放读音（间隔稍长，避免后一个打断前一个）。
  Future<void> _speakAll(List<String> chars) async {
    final f = widget.onSpeak;
    if (f == null) return;
    for (final c in chars) {
      if (!mounted) return;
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
              // CH-141：内容靠上排，顶部不留大块空白（原 CH-91 垂直居中会把内容推到屏中）。
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: _body(),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _LearnNavButton(
                    key: const ValueKey('learn-prev'),
                    label: '上一屏',
                    onPressed: _i == 0 ? null : () => _go(_i - 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LearnNavButton(
                    key: const ValueKey('learn-skip'),
                    label: '跳到要点',
                    onPressed: () => _go(_count - 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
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
          ],
        ),
      ),
    );
  }
}

/// CH-143：底部三按钮窄屏也一行（压小内边距、字过宽时整体缩小）。
class _LearnNavButton extends StatelessWidget {
  const _LearnNavButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: GameSubmitButton.background,
      foregroundColor: GameSubmitButton.foreground,
      disabledBackgroundColor: const Color(0xFFD9DCE5),
      disabledForegroundColor: LxColors.text,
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
      title: '知识卡册',
      report: chineseReportButton(
        targetId: 'learn',
        kind: FeedbackTargetKind.game,
      ),
      phase: 0,
      onClose: () => Navigator.maybeOf(context)?.maybePop(),
      body: cards.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const LxEmptyState(
                  key: ValueKey('cards-empty'),
                  message: '把一课的「学」翻到最后一屏，就能领到这一课的要点卡',
                ),
                // 还没收到的卡先摆出空位，告诉孩子每一张在哪一课拿。
                for (final l in lessons)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: LxCard(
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
                              '${l.title}：把这一课的「学」翻到最后一屏领卡',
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
            child: GameSubmitButton(
              key: const ValueKey('practice-go-learn'),
              label: '先去学',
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
