// 第 6 单元 R5「分数条拼板」练习页（MA-61；MA-199 改版为「分数条工坊」）。
// 合并涂：点格子把两条接起来涂出总份数；拿走涂：点已涂的格子拿走几份；
// 拼成 1：已涂一部分，再涂几份刚好满一整条；排大小：三条同分母分数条从短到长依次点选排好；
// 验算说法：涂一涂验证同学的算式，判断对不对（错的把答案改对）。
// 全部用点按完成（读屏、键盘同样可用），界面刷新只靠 setState，不依赖指针抬手。
// 无倒计时、无排名、答错不扣分；反馈只说「多了/少了/再看看」，不说答案份数。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'learned_knowledge.dart';
import 'math_settlement.dart';
import 'fraction_ops_judge.dart';
import 'math_verdict.dart';

String fractionOpsFeedback(
  FractionOpsItem item, {
  int? shaded,
  FractionCompare? choice,
  List<int>? picked,
  bool? saysRight,
}) {
  if (item.mode == FractionOpsMode.compare) {
    return judgeFractionCompare(item, choice) ? '选对啦！' : '再看看，两条哪条涂得更长？';
  }
  if (item.mode == FractionOpsMode.order) {
    final p = picked ?? const <int>[];
    if (p.length < 3) return '还没排完，三条都要排上去。';
    return judgeFractionOrder(item, p) ? '排对啦！' : '再看看，哪一条涂得最短、哪一条最长？';
  }
  if (item.mode == FractionOpsMode.verify) {
    final s = shaded ?? 0;
    if (saysRight == null || s == 0) return '先涂一涂，再选她的答案对不对。';
    if (s != item.targetShaded) {
      return s > item.targetShaded ? '涂得有点多了，再调一调。' : '涂得有点少了，再调一调。';
    }
    return judgeFractionVerify(item, s, saysRight)
        ? '判断对啦！'
        : '再看看：你涂出来的，和她写的答案一样吗？';
  }
  final s = shaded ?? 0;
  final r = judgeFractionShade(item, s);
  if (r.correct) return '摆对啦！';
  if (s == 0 && item.mode != FractionOpsMode.fillWhole) {
    return '先点一点格子试试吧。';
  }
  return r.tooMany ? '涂得有点多了，再调一调。' : '涂得有点少了，再调一调。';
}

class FractionOpsPracticeLoader extends StatelessWidget {
  const FractionOpsPracticeLoader({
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
              key: Key('fops-load-error'),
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
        return FractionOpsPracticePage(
          items: parseFractionOpsItems(snap.data!),
          groupSize: parseFractionOpsGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class FractionOpsPracticePage extends StatefulWidget {
  const FractionOpsPracticePage({
    super.key,
    required this.items,
    this.groupSize = fractionOpsDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<FractionOpsItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<FractionOpsPracticePage> createState() => _FractionOpsPageState();
}

class _FractionOpsPageState extends State<FractionOpsPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  late Set<int> _shaded = _initialShaded();
  FractionCompare? _choice;
  List<int> _picked = <int>[];
  bool? _saysRight;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  FractionOpsItem get _item => widget.items[_index];

  Set<int> _initialShaded() {
    if (_index >= widget.items.length) return <int>{};
    return {for (var i = 0; i < _item.startShaded; i++) i};
  }

  void _toggleCell(int i) {
    if (_solved) return;
    // 拼成 1：题面上已涂的份是给定的，只能在空格里继续涂。
    if (_item.mode == FractionOpsMode.fillWhole && i < _item.a) return;
    setState(() {
      if (!_shaded.remove(i)) _shaded.add(i);
      _checked = false;
      _feedback = null;
    });
  }

  void _pickBar(int i) {
    if (_solved || _picked.contains(i) || _picked.length >= 3) return;
    setState(() {
      _picked = [..._picked, i];
      _checked = false;
      _feedback = null;
    });
  }

  void _unpick(int slot) {
    if (_solved || slot >= _picked.length) return;
    setState(() {
      _picked = [..._picked]..removeAt(slot);
      _checked = false;
      _feedback = null;
    });
  }

  void _say(bool right) {
    if (_solved) return;
    setState(() {
      _saysRight = right;
      _checked = false;
      _feedback = null;
    });
  }

  void _pick(FractionCompare c) {
    if (_solved) return;
    setState(() {
      _choice = c;
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    // 还没做完整（排序没排满、验算没涂或没选）：只提示，不记作答。
    final incomplete =
        (item.mode == FractionOpsMode.order && _picked.length < 3) ||
        (item.mode == FractionOpsMode.verify &&
            (_saysRight == null || _shaded.isEmpty));
    if (incomplete) {
      setState(() {
        _checked = false;
        _feedback = fractionOpsFeedback(
          item,
          shaded: _shaded.length,
          picked: _picked,
          saysRight: _saysRight,
        );
      });
      return;
    }
    final correct = switch (item.mode) {
      FractionOpsMode.compare => judgeFractionCompare(item, _choice),
      FractionOpsMode.order => judgeFractionOrder(item, _picked),
      FractionOpsMode.verify => judgeFractionVerify(
        item,
        _shaded.length,
        _saysRight,
      ),
      _ => judgeFractionShade(item, _shaded.length).correct,
    };
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = correct;
      _feedback = fractionOpsFeedback(
        item,
        shaded: _shaded.length,
        choice: _choice,
        picked: _picked,
        saysRight: _saysRight,
      );
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _choice = null;
      _picked = <int>[];
      _saysRight = null;
      _shaded = _initialShaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'fops',
        tracker: _tracker,
        learned: knowledgeItems([
          for (var i = 0; i < _count; i++) widget.items[i].prompt,
        ], fractionOpsKnowledge),
        // MA-301：结算页「回到课」是回课页（退出本页），不是再开一层「学」页叠在结算上。
        onBack: widget.onBackToLearn == null
            ? null
            : () => Navigator.of(context).maybePop(),
      );
    }
    final item = _item;
    final board = switch (item.mode) {
      FractionOpsMode.compare => Column(children: _compareBoard(item)),
      FractionOpsMode.order => _orderBoard(item),
      FractionOpsMode.verify => _verifyBoard(item),
      FractionOpsMode.fillWhole => _fillBoard(item),
      _ => _shadeBoard(item),
    };
    return MathPinnedActions(
      key: ValueKey('fops-q$_index'), // 换题时滚动回顶部
      header: Column(
        children: [
          Text('第 ${_index + 1} / $_count 题', key: const Key('fops-progress')),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('fops-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
        ],
      ),
      content: Column(
        children: [
          board,
          if (_solved && _gain(item) != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: Text(_gain(item)!, key: const Key('fops-gain')),
            ),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: (_solved || _checked)
                  ? MathVerdict(
                      ok: _solved,
                      child: Text(_feedback!, key: const Key('fops-feedback')),
                    )
                  : Text(_feedback!, key: const Key('fops-feedback')),
            ),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('fops-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              MathEnsureVisible(
                child: LxButton.secondary(
                  key: const Key('fops-learn'),
                  label: '回去看讲解',
                  onPressed: widget.onBackToLearn,
                ),
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('fops-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : LxButton.primary(
              key: const Key('fops-check'),
              label: '摆好了',
              onPressed: _check,
            ),
    );
  }

  /// 答对后复述正确的说法（验算、拼成 1 题）。
  String? _gain(FractionOpsItem item) {
    final d = item.denominator;
    switch (item.mode) {
      case FractionOpsMode.verify:
        final op = item.verifySub ? '−' : '+';
        return '正确的是：${item.a}/$d $op ${item.b}/$d = ${item.targetShaded}/$d，'
            '加减时分母不变，只算份数。';
      case FractionOpsMode.fillWhole:
        return '${item.a}/$d + ${d - item.a}/$d = $d/$d = 1，涂满整条就是 1。';
      default:
        return null;
    }
  }

  /// 一条分数条：[filled] 为涂色格子集合；[onTap] 为空则只读。
  Widget _strip(
    String keyPrefix,
    int cells,
    Set<int> filled, {
    void Function(int)? onTap,
    double? cellSize,
  }) {
    // 窄屏（360）上 12 格也要放得下：格子随屏宽缩小，最大 32。
    final w = MediaQuery.sizeOf(context).width;
    final size = cellSize ?? ((w - 72) / cells - 2).clamp(16.0, 32.0);
    return Row(
      key: Key('$keyPrefix-strip'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < cells; i++)
          if (onTap == null)
            // 只读的条不进读屏的逐格列表（条下方的文字已说明份数），避免和可点的结果条混在一起。
            ExcludeSemantics(child: _cell(keyPrefix, i, filled, size, null))
          else
            Semantics(
              button: true,
              label: '第 ${i + 1} 格，${filled.contains(i) ? '已涂' : '空'}',
              excludeSemantics: true,
              onTap: () => onTap(i),
              child: _cell(keyPrefix, i, filled, size, onTap),
            ),
      ],
    );
  }

  Widget _cell(
    String keyPrefix,
    int i,
    Set<int> filled,
    double size,
    void Function(int)? onTap,
  ) {
    return GestureDetector(
      key: Key('$keyPrefix-cell-$i'),
      onTap: onTap == null ? null : () => onTap(i),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: filled.contains(i) ? LxColors.brandAccent : null,
          border: Border.all(color: LxColors.brandAccent),
        ),
      ),
    );
  }

  /// 带标注的分数条：条下写「名字：份数/分母」，让拼板和题干对得上。
  Widget _labeled(String keyPrefix, int d, int n, String name) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _strip(keyPrefix, d, _firstN(n)),
        Text('$name：$n/$d', key: Key('$keyPrefix-label')),
      ],
    );
  }

  Set<int> _firstN(int n) => {for (var i = 0; i < n; i++) i};

  /// 加减：上面是参照条（只读），下面是自己涂的结果条。
  Widget _shadeBoard(FractionOpsItem item) {
    final d = item.denominator;
    return Column(
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _labeled('fops-a', d, item.a, '第一条'),
            if (item.mode == FractionOpsMode.add)
              _labeled('fops-b', d, item.b, '第二条'),
          ],
        ),
        const SizedBox(height: 12),
        Text(item.mode == FractionOpsMode.add ? '涂出接起来的份数：' : '点涂色的格子，把它拿走：'),
        const SizedBox(height: 4),
        _strip('fops-result', d, _shaded, onTap: _toggleCell),
        const SizedBox(height: 4),
        Text('现在涂了 ${_shaded.length} 份', key: const Key('fops-count')),
      ],
    );
  }

  /// 拼成 1：上面是题面给的已涂份数（只读），下面的结果条里前面已涂的是给定的，再涂满它。
  Widget _fillBoard(FractionOpsItem item) {
    final d = item.denominator;
    return Column(
      children: [
        _labeled('fops-a', d, item.a, '已涂'),
        const SizedBox(height: 12),
        const Text('再涂几份，刚好涂满整条：'),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            _strip('fops-result', d, _shaded, onTap: _toggleCell),
            if (_shaded.length == d)
              const Text(
                '= 1',
                key: Key('fops-whole-one'),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '再涂了 ${_shaded.length - item.a} 份，现在涂了 ${_shaded.length} 份',
          key: const Key('fops-count'),
        ),
      ],
    );
  }

  /// 排大小：三条同分母的分数条（题面顺序），依次点选排进「短 → 长」的三个位置；点已排的位置可取回。
  Widget _orderBoard(FractionOpsItem item) {
    final d = item.denominator;
    final solved = _solved;
    return Column(
      children: [
        const Text('点选分数条，从最短排到最长：'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 2,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Opacity(
                opacity: _picked.contains(i) ? 0.35 : 1,
                child: Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: '分数条 ${i + 1}，涂了 ${item.parts[i]} 格，共 $d 格',
                  onTap: () => _pickBar(i),
                  child: GestureDetector(
                    key: Key('fops-order-bar-$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _pickBar(i),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: _strip(
                        'fops-order-src-$i',
                        d,
                        {for (var k = 0; k < item.parts[i]; k++) k},
                        cellSize:
                            ((MediaQuery.sizeOf(context).width - 72) / d - 2)
                                .clamp(14.0, 22.0),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('短  →  长'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var k = 0; k < 3; k++)
              Semantics(
                button: k < _picked.length,
                excludeSemantics: true,
                label: k < _picked.length
                    ? '第 ${k + 1} 位，已放，点一下取回'
                    : '第 ${k + 1} 位，空',
                onTap: k < _picked.length ? () => _unpick(k) : null,
                child: GestureDetector(
                  key: Key('fops-order-slot-$k'),
                  behavior: HitTestBehavior.opaque,
                  onTap: k < _picked.length ? () => _unpick(k) : null,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      border: Border.all(color: LxColors.brandAccent),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: k < _picked.length
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _strip(
                                'fops-order-slot-$k',
                                d,
                                {
                                  for (
                                    var j = 0;
                                    j < item.parts[_picked[k]];
                                    j++
                                  )
                                    j,
                                },
                                cellSize:
                                    ((MediaQuery.sizeOf(context).width - 96) /
                                                d -
                                            2)
                                        .clamp(12.0, 18.0),
                              ),
                              // 排对之后「份数」才亮出来。
                              if (solved)
                                Text(
                                  '${item.parts[_picked[k]]}/$d',
                                  key: Key('fops-order-label-$k'),
                                ),
                            ],
                          )
                        : const SizedBox(
                            width: 60,
                            height: 28,
                            child: Center(child: Text('空')),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// 验算说法：同学的算式写在上面；参照条只读，自己涂一涂验证，再判断她的答案对不对。
  Widget _verifyBoard(FractionOpsItem item) {
    final d = item.denominator;
    return Column(
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _labeled('fops-a', d, item.a, item.verifySub ? '被减的条' : '第一条'),
            if (!item.verifySub) _labeled('fops-b', d, item.b, '第二条'),
          ],
        ),
        const SizedBox(height: 12),
        Text(item.verifySub ? '点涂色的格子，拿走 ${item.b} 份，看剩几份：' : '涂出接起来的份数：'),
        const SizedBox(height: 4),
        _strip('fops-result', d, _shaded, onTap: _toggleCell),
        const SizedBox(height: 4),
        Text('你涂出了 ${_shaded.length}/$d', key: const Key('fops-count')),
        const SizedBox(height: 12),
        Text(
          '她写的：${item.a}/$d ${item.verifySub ? '−' : '+'} ${item.b}/$d = '
          '${item.claimNumerator}/${item.claimDenominator}',
          key: const Key('fops-claim'),
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            for (final right in const [true, false])
              _saysRight == right
                  ? LxButton.primary(
                      key: Key('fops-verify-${right ? 'right' : 'wrong'}'),
                      label: right ? '她的答案对' : '她的答案不对',
                      expand: false,
                      onPressed: _solved ? null : () => _say(right),
                    )
                  : LxButton.secondary(
                      key: Key('fops-verify-${right ? 'right' : 'wrong'}'),
                      label: right ? '她的答案对' : '她的答案不对',
                      expand: false,
                      onPressed: _solved ? null : () => _say(right),
                    ),
          ],
        ),
      ],
    );
  }

  /// 比较：两条并排，再选大于/小于/等于。
  List<Widget> _compareBoard(FractionOpsItem item) {
    final d = item.denominator;
    const names = {
      FractionCompare.greater: '上面长',
      FractionCompare.less: '下面长',
      FractionCompare.equal: '一样长',
    };
    return [
      _strip('fops-left', d, _firstN(item.a)),
      const SizedBox(height: 8),
      _strip('fops-right', d, _firstN(item.b)),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        children: [
          for (final c in FractionCompare.values)
            _choice == c
                ? LxButton.primary(
                    key: Key('fops-choice-${c.name}'),
                    label: names[c]!,
                    expand: false,
                    onPressed: _solved ? null : () => _pick(c),
                  )
                : LxButton.secondary(
                    key: Key('fops-choice-${c.name}'),
                    label: names[c]!,
                    expand: false,
                    onPressed: _solved ? null : () => _pick(c),
                  ),
        ],
      ),
    ];
  }
}
