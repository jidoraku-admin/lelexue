// CH-138 第二阶段：交叉填字页。两个词十字相交，从下面的字里选一个填进当前格；
// 填完停在结算页，列出这两个词（再玩一次换一组／退出）。无倒计时、体力、排行榜。

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart'
    show LessonScaffold, LxButton, LxColors;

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
  late CrosswordSession? _s = _make();
  bool _bounce = false;
  bool _guide = true;
  String? _open;

  CrosswordSession? _make() {
    final p = pickCrossPair(widget.words, _round);
    return p == null ? null : CrosswordSession(p, widget.onAnswer);
  }

  void _tap(int b) {
    final s = _s!;
    setState(() {
      _guide = false;
      final o = s.tapBank(b);
      _bounce = o == CrossOutcome.bounced;
      if (o == CrossOutcome.filled && s.isDone) widget.onComplete?.call();
    });
  }

  void _again() => setState(() {
    _round++;
    _s = _make();
    _bounce = false;
    _open = null;
  });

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
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              '这一局你填出了这两个词',
              key: ValueKey('cross-result'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, color: LxColors.text),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 24,
              children: [
                for (final w in [s.pair.across, s.pair.down])
                  InkWell(
                    key: ValueKey('cross-learned-$w'),
                    onTap: () => setState(() => _open = _open == w ? null : w),
                    child: Text(
                      w,
                      style: TextStyle(
                        fontSize: 28,
                        color: LxColors.text,
                        decoration: _open == w
                            ? TextDecoration.underline
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            if (_open != null) ...[
              const SizedBox(height: 12),
              Text(
                widget.explanations[_open] ?? '「$_open」是本单元课本里的词语。',
                key: const ValueKey('cross-explain'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: LxColors.text),
              ),
            ],
            const SizedBox(height: 16),
            LxButton.primary(
              key: const ValueKey('cross-again'),
              label: '再玩一次',
              onPressed: _again,
            ),
            const SizedBox(height: 8),
            LxButton.secondary(
              key: const ValueKey('cross-exit'),
              label: '退出',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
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
