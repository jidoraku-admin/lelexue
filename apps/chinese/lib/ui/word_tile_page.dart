// CH-86 要求页 02：词卡拖拼页。把词卡拖进句子的空里，句子当场变成一句话；
// 可换词不限次，选定后点「就这个」确认。无计时，不扣分。
// 词卡用 Flutter 自带 Draggable/DragTarget（DragBuildView 只支持固定网格槽位，不合句中空位，故自写）。

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show
        FeedbackSheet,
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        SettlementLearnedItem,
        SettlementPanel;

import '../domain/word_tile_data.dart';
import '../feedback_entry.dart';
import '../domain/word_tile_session.dart';

class WordTilePage extends StatefulWidget {
  const WordTilePage({
    super.key,
    required this.items,
    required this.onAnswer,
    this.title = '词卡拖拼',
    this.onComplete,
    this.groupSize = 6,
  });

  /// CH-136 ①：每组题数（5–8），一组一结算，避免单课 51 题一次做完。
  final int groupSize;

  final List<WordTileItem> items;
  final AnswerReporter onAnswer;
  final String title;
  final VoidCallback? onComplete;

  @override
  State<WordTilePage> createState() => _WordTilePageState();
}

class _WordTilePageState extends State<WordTilePage> {
  int _group = 0;
  late WordTileSession _s = _newSession();

  int get _groupCount => (widget.items.length / widget.groupSize).ceil();
  bool get _lastGroup => _group >= _groupCount - 1;

  WordTileSession _newSession() {
    final start = _group * widget.groupSize;
    final end = (start + widget.groupSize).clamp(0, widget.items.length);
    return WordTileSession(widget.items.sublist(start, end), widget.onAnswer);
  }

  String? _hint;
  bool _wrongNow = false;
  String _wrongMsg = '换个词再读一读，不限次数';

  void _place(int slot, String word) {
    setState(() {
      _s.place(slot, word);
      _hint = _s.hintFor(word);
      _wrongNow = false;
    });
  }

  void _tapWord(String word) {
    final i = _s.slots.indexOf(null);
    if (i >= 0) _place(i, word);
  }

  void _confirm() {
    setState(() {
      final before = _s.slots;
      final cur = _s.current!;
      final out = _s.confirm();
      _wrongNow = out == WordTileOutcome.wrong;
      _hint = null;
      if (_wrongNow) {
        for (var i = 0; i < cur.blanks; i++) {
          if (before[i] != cur.answers[i]) {
            final w = before[i]!.runes.length == 1 ? '字' : '词';
            _wrongMsg = '「${before[i]}」放在这里读不通，换个$w再读一读';
            break;
          }
        }
      }
      if (_s.isDone && _lastGroup) widget.onComplete?.call();
    });
  }

  void _next() => setState(() {
    _group++;
    _s = _newSession();
    _hint = null;
    _wrongNow = false;
  });

  void _again() => setState(() {
    _group = 0;
    _s = _newSession();
    _hint = null;
    _wrongNow = false;
  });

  /// 结算页「这一局学到了什么」：本组每句填好后的整句，加上题目数据里的句意提示。
  List<SettlementLearnedItem> _learnedItems() => [
    for (final it in _s.items)
      SettlementLearnedItem(
        title: it.answers.join('、'),
        explanation: [
          _filled(it),
          for (final a in it.answers)
            if (it.hints[a] != null) it.hints[a]!,
        ].join('\n'),
      ),
  ];

  String _filled(WordTileItem it) {
    var i = 0;
    return it.sentence.replaceAllMapped(wordTileBlank, (_) => it.answers[i++]);
  }

  Widget _chip(String word, {Key? key, VoidCallback? onTap}) => GestureDetector(
    key: key,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: LxColors.background,
        border: Border.all(color: LxColors.outline),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        word,
        style: const TextStyle(fontSize: 22, color: LxColors.text),
      ),
    ),
  );

  Widget _slot(int i) {
    final word = _s.slots[i];
    return DragTarget<String>(
      key: ValueKey('wt-slot-$i'),
      onAcceptWithDetails: (d) => _place(i, d.data),
      builder: (context, candidate, _) => word == null
          ? Container(
              width: 72,
              height: 40,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: LxColors.text, width: 2),
                ),
              ),
            )
          : _chip(word, onTap: () => setState(() => _s.remove(i))),
    );
  }

  Widget _sentence(WordTileItem item) {
    final parts = item.sentence.split(wordTileBlank);
    final kids = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        kids.add(
          Text(
            parts[i],
            style: const TextStyle(fontSize: 24, color: LxColors.text),
          ),
        );
      }
      if (i < parts.length - 1) kids.add(_slot(i));
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 8,
      children: kids,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _s.current;
    if (item == null) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'word_tile',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: _s.total,
        total: _s.total,
        onClose: () => Navigator.of(context).maybePop(),
        body: Column(
          children: [
            if (_groupCount > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '第 ${_group + 1} / $_groupCount 组完成',
                  key: const ValueKey('wt-group'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
              ),
            Text(
              '你用对了 ${_s.items.fold<int>(0, (n, i) => n + i.blanks)} 个词',
              key: const ValueKey('wt-result'),
              style: const TextStyle(fontSize: 22, color: LxColors.text),
            ),
            Expanded(
              child: SettlementPanel(
                key: const ValueKey('wt-settlement'),
                completed: true,
                firstTryCorrect: _s.firstTryCorrect,
                total: _s.total,
                learned: _learnedItems(),
                nextLabel: _lastGroup ? '下一步' : '下一组',
                onNext: _lastGroup
                    ? () => Navigator.of(context).maybePop()
                    : _next,
                onReplay: _lastGroup ? _again : null,
                onBackToLesson: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title,
      report: chineseReportButton(
        targetId: 'word_tile',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: _s.step,
      total: _s.total,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '把词卡拖进空里，读读这句话',
            key: ValueKey('wt-prompt'),
            textAlign: TextAlign.center,
            style: TextStyle(color: LxColors.textSecondary),
          ),
          const SizedBox(height: 12),
          LxCard(child: _sentence(item)),
          const SizedBox(height: 8),
          Text(
            _s.currentSentence,
            key: const ValueKey('wt-sentence'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: LxColors.text),
          ),
          if (_hint != null)
            Text(
              _hint!,
              key: const ValueKey('wt-hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: LxColors.textSecondary),
            ),
          if (_s.wrongCount >= 2)
            const Text(
              '提示：只留下两个词，想想哪个读起来通顺',
              key: ValueKey('wt-narrow'),
              textAlign: TextAlign.center,
              style: TextStyle(color: LxColors.textSecondary),
            ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final w in _s.tray)
                Draggable<String>(
                  data: w,
                  feedback: Material(
                    color: Colors.transparent,
                    child: _chip(w),
                  ),
                  childWhenDragging: Opacity(opacity: 0.3, child: _chip(w)),
                  child: _chip(
                    w,
                    key: ValueKey('wt-word-$w'),
                    onTap: () => _tapWord(w),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_wrongNow)
            FeedbackSheet.explain(
              key: const ValueKey('wt-wrong'),
              message: _wrongMsg,
              title: '没关系，再试试',
              onContinue: () => setState(() => _wrongNow = false),
            )
          else
          // 禁用的主按钮是半透明橙底白字，几乎看不到字（只剩空胶囊）；
          // 未填满时改用深字次按钮，填满后换回主按钮。
          if (_s.allFilled)
            LxButton.primary(
              key: const ValueKey('wt-confirm'),
              label: '就这个',
              onPressed: _confirm,
            )
          else
            const LxButton.secondary(
              key: ValueKey('wt-confirm'),
              label: '就这个（先把空填满）',
              onPressed: null,
            ),
        ],
      ),
    );
  }
}
