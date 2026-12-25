// CH-138 第二阶段：交叉填字页。两个词十字相交，从下面的字里选一个填进当前格；
// 填完停在结算页，列出这两个词（再玩一次换一组／退出）。无倒计时、体力、排行榜。

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxColors, SettlementLearnedItem, SettlementPanel;

import '../domain/crossword_session.dart';
import '../feedback_entry.dart';
import 'tap_guide.dart';

class CrosswordPage extends StatefulWidget {
  const CrosswordPage({
    super.key,
    required this.words,
    required this.onAnswer,
    this.title = '交叉填字',
    this.explanations = const {},
    this.onComplete,
  });

  final List<String> words;

  /// 词 → 课本解析，结算页点词展开。
  final Map<String, String> explanations;
  final AnswerReporter onAnswer;
  final String title;
  final VoidCallback? onComplete;

  @override
  State<CrosswordPage> createState() => _CrosswordPageState();
}

class _CrosswordPageState extends State<CrosswordPage> {
  int _round = 0;
  late List<CrossPair> _pairs = pickCrossPairs(widget.words, _round);
  int _stage = 0;
  int _doneFirstTry = 0;
  int _doneTotal = 0;
  late CrosswordSession? _s = _make();
  bool _bounce = false;
  bool _guide = true;

  CrosswordSession? _make() => _stage < _pairs.length
      ? CrosswordSession(_pairs[_stage], widget.onAnswer)
      : null;

  bool get _lastStage => _stage >= _pairs.length - 1;

  void _nextStage() => setState(() {
    final s = _s!;
    _doneFirstTry += s.firstTryCorrect;
    _doneTotal += s.blankCount;
    _stage++;
    _s = _make();
    _bounce = false;
  });

  void _tap(int b) {
    final s = _s!;
    setState(() {
      _guide = false;
      final o = s.tapBank(b);
      _bounce = o == CrossOutcome.bounced;
      if (o == CrossOutcome.filled && s.isDone && _lastStage) {
        widget.onComplete?.call();
      }
    });
  }

  void _again() => setState(() {
    _round++;
    _pairs = pickCrossPairs(widget.words, _round);
    _stage = 0;
    _doneFirstTry = 0;
    _doneTotal = 0;
    _s = _make();
    _bounce = false;
  });

  /// 线索：取课本解析第一句，把词本身遮成「□」，没有解析时只写字数。
  String _clue(String w) {
    final e = widget.explanations[w];
    final n = w.runes.length;
    if (e == null || e.trim().isEmpty) return '$n 个字的词';
    var first = e.split(RegExp('[。！？]')).first.trim();
    if (first.isEmpty) return '$n 个字的词';
    first = first.replaceAll(w, '□' * n);
    return first.runes.length > 28
        ? '${String.fromCharCodes(first.runes.take(28))}…'
        : first;
  }

  Widget _box(String t, {bool on = false, bool dim = false}) => Container(
    width: 52,
    height: 52,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: dim ? LxColors.outline : LxColors.background,
      border: Border.all(
        color: on ? LxColors.text : LxColors.outline,
        width: on ? 3 : 1,
      ),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(t, style: const TextStyle(fontSize: 24, color: LxColors.text)),
  );

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'crossword',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: 0,
        total: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: Text('这一课的词暂时排不成交叉填字')),
      );
    }
    final total = s.blankCount;
    if (s.isDone && !_lastStage) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'crossword',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: total,
        total: total,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('填出了「${s.pair.across}」和「${s.pair.down}」'),
              const SizedBox(height: 16),
              ElevatedButton(
                key: const ValueKey('cross-next-stage'),
                onPressed: _nextStage,
                child: Text('下一组（${_stage + 2}/${_pairs.length}）'),
              ),
            ],
          ),
        ),
      );
    }
    if (s.isDone) {
      return LessonScaffold(
        subject: 'chinese',
        title: widget.title,
        report: chineseReportButton(
          targetId: 'crossword',
          kind: FeedbackTargetKind.game,
        ),
        phase: 1,
        step: total,
        total: total,
        onClose: () => Navigator.of(context).maybePop(),
        body: SettlementPanel(
          key: const ValueKey('cross-result'),
          firstTryCorrect: _doneFirstTry + s.firstTryCorrect,
          total: _doneTotal + total,
          rewardText: '这一局你填出了 ${_pairs.length * 2} 个词',
          learned: [
            for (final p in _pairs)
              for (final w in [p.across, p.down])
                SettlementLearnedItem(
                  title: w,
                  explanation: widget.explanations[w] ?? '「$w」是本单元课本里的词语。',
                ),
          ],
          onReplay: _again,
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    final rows = s.cells.map((c) => c.row).reduce((a, b) => a > b ? a : b) + 1;
    final cols = s.cells.map((c) => c.col).reduce((a, b) => a > b ? a : b) + 1;
    return LessonScaffold(
      subject: 'chinese',
      title: widget.title,
      report: chineseReportButton(
        targetId: 'crossword',
        kind: FeedbackTargetKind.game,
      ),
      phase: 1,
      step: s.filledCount,
      total: total,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '点一格，再从下面选字填进去',
            textAlign: TextAlign.center,
            style: TextStyle(color: LxColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            '横：${_clue(s.pair.across)}',
            key: const ValueKey('cross-clue-across'),
            textAlign: TextAlign.center,
          ),
          Text(
            '竖：${_clue(s.pair.down)}',
            key: const ValueKey('cross-clue-down'),
            textAlign: TextAlign.center,
          ),
          if (_guide) const TapGuide(label: '点一下下面的字'),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              width: cols * 56.0,
              height: rows * 56.0,
              child: Stack(
                children: [
                  for (var i = 0; i < s.cells.length; i++)
                    Positioned(
                      left: s.cells[i].col * 56.0,
                      top: s.cells[i].row * 56.0,
                      child: GestureDetector(
                        key: ValueKey('cross-cell-$i'),
                        onTap: () => setState(() => s.select(i)),
                        child: _box(
                          s.isFilled(i) ? s.cells[i].char : '',
                          on: s.selected == i,
                          dim: s.cells[i].given,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_bounce)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '这格不是这个字，再试试',
                key: ValueKey('cross-bounce'),
                textAlign: TextAlign.center,
                style: TextStyle(color: LxColors.textSecondary),
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final b in s.shownOrder)
                if (!s.isBankUsed(b))
                  GestureDetector(
                    key: ValueKey('cross-bank-$b'),
                    onTap: () => _tap(b),
                    child: _box(s.bank[b]),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
