// 第 2 单元 R2「算式拆解台」练习页（MA-61）。
// 算式拆成一串运算牌：学生把运算牌拖进「先后」槽排顺序（点一下也行），括号题再选括号圈哪一段；
// 点「执行」后逐步亮出每一步的结果块，顺序不对结果不同，当场看见。
// 无倒计时、无排名、答错不扣分；反馈只说方向与学生自己算出的结果，不给正确答案数值。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'expr_judge.dart';

/// 括号选项：所有长度 ≥2 且不是整式的连续操作数范围。
List<ParenSpan> exprParenChoices(ExprItem item) => [
  for (var s = 0; s < item.operandCount; s++)
    for (var e = s + 1; e < item.operandCount; e++)
      if (!(s == 0 && e == item.operandCount - 1)) ParenSpan(s, e),
];

/// 答错提示：只说方向，附学生自己算出的结果，不含正确答案。
String exprFeedback(
  ExprItem item,
  List<int> chosenOrder,
  ParenSpan? chosenParens,
) {
  if (chosenOrder.length < item.opCount) return '运算牌还没排完，每一步都要排进去。';
  final r = judgeExpr(item, chosenOrder, chosenParens);
  if (r.correct) return '顺序对啦！一步一步算下去，结果就出来了。';
  if (!r.parensCorrect) return '括号圈的位置不太对，想想哪一步要先算。';
  final t = traceSteps(item, chosenOrder);
  if (t == null) return '按这个顺序算，中间会出现除不尽或不够减的情况，换个顺序试试。';
  final right = traceSteps(item, item.order);
  if (right != null && right.last.value == t.last.value) {
    // 同级运算换了次序，结果恰好一样（如 7×4÷2 与 4÷2 再乘 7 都是 14）：
    // 不能再说「看看结果会不会不一样」，改说规则（MA-308）。
    return '按你的顺序，最后也是 ${t.last.value}，结果碰巧一样；'
        '但这一题的算法要按规则来，再看看先算哪一步。';
  }
  return '按你的顺序，最后算出 ${t.last.value}。'
      '换一换先算哪一步，看看结果会不会不一样。';
}

/// 执行记录一行：牌面写的是原式里该运算符左右的数。学生先放别的牌时，这张牌两边
/// 此刻的数可能已经变了（如先算了 6−4=2，「20 − 6」这时是 20 和 2），文案要说清，
/// 不能让牌上的 6 和算式里的 2 对不上（MA-192）。
String exprTraceText(
  ExprItem item,
  int i,
  ExprStepLine line,
  ParenSpan? parens,
) {
  final label = item.cardLabel(line.opIndex, parens: parens);
  final op = line.op == '-' ? '−' : line.op;
  final actual = '${line.left} $op ${line.right}';
  if (label.replaceAll(' ', '') == actual.replaceAll(' ', '')) {
    return '第 ${i + 1} 步：${line.text}';
  }
  return '第 ${i + 1} 步：你放的牌「$label」，这时它两边是 ${line.left} 和 ${line.right}，'
      '算出 ${line.text}';
}

class ExprPracticeLoader extends StatelessWidget {
  const ExprPracticeLoader({
    super.key,
    required this.loadSource,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: loadSource(),
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            const Center(
              key: Key('expr-load-error'),
              child: Text('这组题暂时打不开，先去做别的题吧。'),
            ),
          );
        }
        if (!snap.hasData) {
          return mathLoadFrame(
            context,
            const Center(
              child: LxSkeleton(delay: Duration.zero, height: 120, width: 240),
            ),
          );
        }
        return ExprPracticePage(
          items: parseExprItems(snap.data!),
          groupSize: parseExprGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class ExprPracticePage extends StatefulWidget {
  const ExprPracticePage({
    super.key,
    required this.items,
    this.groupSize = exprDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<ExprItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（不累七条第 5 条）。
  final VoidCallback? onBackToLearn;

  @override
  State<ExprPracticePage> createState() => _ExprPracticePageState();
}

class _ExprPracticePageState extends State<ExprPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _executed = false;
  String? _feedback;
  final List<int> _order = [];
  ParenSpan? _parens;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  ExprItem get _item => widget.items[_index];

  void _reset() {
    _order.clear();
    _parens = null;
    _executed = false;
    _feedback = null;
  }

  void _place(int k) {
    if (_solved || _order.contains(k) || _order.length >= _item.opCount) return;
    setState(() {
      _order.add(k);
      _executed = false;
      _feedback = null;
    });
  }

  void _removeAt(int i) {
    if (_solved) return;
    setState(() {
      _order.removeAt(i);
      _executed = false;
      _feedback = null;
    });
  }

  void _run() {
    final item = _item;
    if (_order.length < item.opCount) {
      setState(() => _feedback = exprFeedback(item, _order, _parens));
      return;
    }
    final r = judgeExpr(item, _order, _parens);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _executed = true;
      _solved = r.correct;
      _feedback = exprFeedback(item, _order, _parens);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'expr',
        tracker: _tracker,
        learned: mathLearnedItems([
          for (var i = 0; i < _count; i++)
            (title: widget.items[i].prompt, hint: widget.items[i].hint),
        ]),
        // MA-301：结算页「回到课」是回课页（退出本页），不是再开一层「学」页叠在结算上。
        onBack: widget.onBackToLearn == null
            ? null
            : () => Navigator.of(context).maybePop(),
      );
    }
    final item = _item;
    // 括号没选对时不列步骤结果：步骤按正确的括号算，会和正确答案一模一样（MA-308）。
    final parensWrong = item.askParens && item.parens != _parens;
    final trace = _executed && !parensWrong ? traceSteps(item, _order) : null;
    // MA-200：「执行/下一题」固定在底部（MathPinnedActions），360×640 下第 2 题起三张牌、
    // 步骤结果变长时按钮也不会被推出屏外；题号固定在顶部，其余内容在中间滚动。
    return MathPinnedActions(
      key: ValueKey('expr-scroll-$_index'),
      // MA-301：题干和算式一起固定在顶部，摆错后反馈出现、内容滚动时题干不会被顶出屏。
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('expr-progress'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            item.prompt,
            key: const Key('expr-prompt'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
          Text(
            item.formula(withParens: _parens),
            key: const Key('expr-formula'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: Column(
        children: [
          if (item.askParens) ...[
            const SizedBox(height: 12),
            const Text('括号牌：选一段圈起来'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _parenChip(item, null),
                for (final s in exprParenChoices(item)) _parenChip(item, s),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Text('运算牌：拖进下面的先后槽，或点一下放进去'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final k in exprDisplayOrder(item))
                _opCard(item, k, enabled: !_order.contains(k) && !_solved),
            ],
          ),
          const SizedBox(height: 12),
          _slots(item),
          if (trace != null) ...[
            const SizedBox(height: 12),
            Column(
              key: const Key('expr-trace'),
              children: [
                for (var i = 0; i < trace.length; i++)
                  Text(
                    exprTraceText(item, i, trace[i], _parens),
                    key: Key('expr-trace-$i'),
                  ),
              ],
            ),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              // 执行后顺序不对：红色 ✗ 标出来，对了用绿色 ✓（和选择题一致）。
              child: Text(
                _executed
                    ? (_solved ? '✓ $_feedback' : '✗ $_feedback')
                    : _feedback!,
                key: const Key('expr-feedback'),
                style: _executed
                    ? TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _solved ? LxColors.correct : LxColors.error,
                      )
                    : null,
              ),
            ),
            if (!_solved && _executed && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('expr-hint')),
            if (!_solved && _executed && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('expr-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('expr-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : Row(
              children: [
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('expr-reset'),
                    label: '重新排',
                    onPressed: () => setState(_reset),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.primary(
                    key: const Key('expr-run'),
                    label: '执行',
                    onPressed: _run,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _parenChip(ExprItem item, ParenSpan? span) {
    final selected = _parens == span;
    final label = span == null ? '不加括号' : _spanText(item, span);
    return GestureDetector(
      key: Key(
        'expr-paren-${span == null ? 'none' : '${span.start}-${span.end}'}',
      ),
      onTap: _solved
          ? null
          : () => setState(() {
              _parens = span;
              _executed = false;
              _feedback = null;
            }),
      child: LxCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        outlineColor: selected ? LxColors.brandAccent : null,
        child: Text(label),
      ),
    );
  }

  String _spanText(ExprItem item, ParenSpan s) {
    final b = StringBuffer('(');
    for (var i = s.start; i <= s.end; i++) {
      b.write(item.tokens[2 * i]);
      if (i < s.end) {
        b.write(' ${item.operatorAt(i) == '-' ? '−' : item.operatorAt(i)} ');
      }
    }
    b.write(')');
    return b.toString();
  }

  Widget _opCard(ExprItem item, int k, {required bool enabled}) {
    final chip = LxCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: enabled ? LxColors.explainBg : LxColors.background,
      child: Text(
        item.cardLabel(k, parens: _parens),
        style: const TextStyle(fontSize: 18),
      ),
    );
    if (!enabled) return KeyedSubtree(key: Key('expr-card-$k'), child: chip);
    // 只认上下拖：默认的 Draggable 一按下就开始拖，点一下就不会触发 onTap。
    return Draggable<int>(
      key: Key('expr-card-$k'),
      data: k,
      affinity: Axis.vertical,
      feedback: Material(type: MaterialType.transparency, child: chip),
      childWhenDragging: Opacity(opacity: 0.4, child: chip),
      child: GestureDetector(onTap: () => _place(k), child: chip),
    );
  }

  Widget _slots(ExprItem item) => DragTarget<int>(
    onWillAcceptWithDetails: (d) => !_solved && !_order.contains(d.data),
    onAcceptWithDetails: (d) => _place(d.data),
    builder: (context, candidate, rejected) => LxCard(
      key: const Key('expr-slots'),
      outlineColor: candidate.isNotEmpty ? LxColors.brandAccent : null,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < item.opCount; i++)
              GestureDetector(
                key: Key('expr-slot-$i'),
                onTap: i < _order.length ? () => _removeAt(i) : null,
                child: LxCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Text(
                    i < _order.length
                        ? '先后 ${i + 1}：${item.cardLabel(_order[i], parens: _parens)}'
                        : '先后 ${i + 1}：空',
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
