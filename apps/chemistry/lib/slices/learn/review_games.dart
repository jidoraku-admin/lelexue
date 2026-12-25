import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/appendix_review_loader.dart';
import '../chem_settlement.dart';
import '../lab_art/lab_art.dart';

/// 「复习与提高」里的三个小游戏：仪器点名配图、单元配对、单元快速分类。
/// 题目全部由附录仪器与「整理与提升」数据生成，顺序固定（不随机），方便复现与测试。

/// 附录仪器 id 对应的示意画；没有画的仪器不进游戏。
const Map<String, LabInstrument> instrumentArt = {
  'tube': LabInstrument.tube,
  'beaker': LabInstrument.beaker,
  'cylinder': LabInstrument.cylinder,
  'gasjar': LabInstrument.gasJar,
  'dropper_bottle': LabInstrument.dropperBottle,
  'stand': LabInstrument.stand,
  'funnel': LabInstrument.funnel,
  'flask': LabInstrument.flask,
  'lamp': LabInstrument.lamp,
};

const _text = TextStyle(color: LxColors.text);
const _bold = TextStyle(
  fontWeight: FontWeight.w800,
  color: LxColors.text,
  fontSize: 17,
);

/// 一局小游戏结束后：结算页，可再玩。
class _Done extends StatelessWidget {
  const _Done({
    required this.right,
    required this.total,
    required this.learned,
    required this.onReplay,
  });
  final int right;
  final int total;
  final List<SettlementLearnedItem> learned;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) => ChemSettlement(
    firstTryCorrect: right,
    total: total,
    learned: learned,
    onReplay: onReplay,
  );
}

/// 底部固定的「下一题」按钮。
Widget _bottomNext(Key key, String label, VoidCallback? onTap) => Padding(
  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
  child: LxButton.primary(key: key, label: label, onPressed: onTap),
);

// ───────────────────────── 仪器点名配图 ─────────────────────────

/// 一道仪器题：[byName] 为 true 时给名字、选图；否则给用途、选图。
class InstrumentQuestion {
  const InstrumentQuestion(this.target, this.options, this.byName);
  final AppendixInstrument target;
  final List<AppendixInstrument> options;
  final bool byName;

  String get prompt =>
      byName ? '哪一幅是「${target.name}」？' : '谁的用途是：${target.use}？';
}

/// 按固定规则出题：每件有画的仪器出一题，名字题与用途题交替，
/// 4 个图片选项 = 正确 + 依次错位取的 3 件；正确项的位置随题号轮换。
List<InstrumentQuestion> buildInstrumentQuestions(
  List<AppendixInstrument> all,
) {
  final list = [
    for (final i in all)
      if (instrumentArt.containsKey(i.id)) i,
  ];
  final n = list.length;
  final optionCount = n < 4 ? n : 4;
  return [
    for (var i = 0; i < n; i++)
      () {
        final wrong = <AppendixInstrument>[];
        for (final d in [1, 3, 5, 2, 4, 6, 7, 8]) {
          final o = list[(i + d) % n];
          if (o.id != list[i].id && !wrong.any((w) => w.id == o.id)) {
            wrong.add(o);
          }
          if (wrong.length >= optionCount - 1) break;
        }
        final opts = [...wrong]..insert(i % optionCount, list[i]);
        return InstrumentQuestion(list[i], opts, i.isEven);
      }(),
  ];
}

class InstrumentGame extends StatefulWidget {
  const InstrumentGame({super.key, required this.instruments});
  final List<AppendixInstrument> instruments;

  @override
  State<InstrumentGame> createState() => _InstrumentGameState();
}

class _InstrumentGameState extends State<InstrumentGame> {
  late List<InstrumentQuestion> _qs = buildInstrumentQuestions(
    widget.instruments,
  );
  int _i = 0;
  String? _picked;
  int _right = 0;
  bool _done = false;

  void _reset() => setState(() {
    _qs = buildInstrumentQuestions(widget.instruments);
    _i = 0;
    _picked = null;
    _right = 0;
    _done = false;
  });

  void _pick(AppendixInstrument o) {
    if (_picked != null) return;
    setState(() {
      _picked = o.id;
      if (o.id == _qs[_i].target.id) _right++;
    });
  }

  void _next() => setState(() {
    if (_i < _qs.length - 1) {
      _i++;
      _picked = null;
    } else {
      _done = true;
    }
  });

  @override
  Widget build(BuildContext context) {
    if (_qs.isEmpty) return const Center(child: Text('暂无仪器题'));
    if (_done) {
      return _Done(
        right: _right,
        total: _qs.length,
        onReplay: _reset,
        learned: [
          for (final q in _qs)
            SettlementLearnedItem(
              title: q.target.name,
              explanation: '用途：${q.target.use}。注意：${q.target.caution}',
            ),
        ],
      );
    }
    final q = _qs[_i];
    final picked = _picked;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '仪器点名 ${_i + 1}/${_qs.length}',
                  key: Key('inst-q-$_i'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(q.prompt, key: const Key('inst-prompt'), style: _bold),
                const SizedBox(height: 12),
                for (var r = 0; r < q.options.length; r += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        for (var k = r; k < r + 2; k++)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: k.isOdd ? 10 : 0),
                              child: k < q.options.length
                                  ? _card(q, q.options[k], picked)
                                  : const SizedBox.shrink(),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (picked != null) ...[
                  Text(
                    picked == q.target.id
                        ? '答对了！${q.target.name}：${q.target.use}。'
                        : '这是${q.target.name}：${q.target.use}。',
                    key: const Key('inst-result'),
                    style: _text,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '注意：${q.target.caution}（只在老师指导下使用）',
                    style: const TextStyle(color: LxColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ),
        _bottomNext(
          const Key('inst-next'),
          _i == _qs.length - 1 ? '看结果' : '下一题',
          picked == null ? null : _next,
        ),
      ],
    );
  }

  Widget _card(InstrumentQuestion q, AppendixInstrument o, String? picked) {
    final isTarget = o.id == q.target.id;
    final isPicked = picked == o.id;
    final reveal = picked != null;
    final border = reveal && isTarget
        ? LxColors.correct
        : isPicked
        ? LxColors.brandStart
        : LxColors.tileEdge;
    return Semantics(
      button: true,
      label: reveal ? o.name : '仪器图 ${q.options.indexOf(o) + 1}',
      child: GestureDetector(
        key: Key('inst-opt-${o.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(o),
        child: Container(
          height: 150,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: reveal && isTarget ? LxColors.correctBg : Colors.white,
            border: Border.all(
              color: border,
              width: reveal && isTarget ? 3 : 2,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => InstrumentArt(
                    instrumentArt[o.id]!,
                    size: c.biggest.shortestSide,
                    flame: o.id == 'lamp',
                  ),
                ),
              ),
              SizedBox(
                height: 22,
                child: Text(
                  reveal ? o.name : '',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: LxColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── 单元配对 ─────────────────────────

/// 右栏摘要的固定错位顺序：位置 p 放第 (3p+1) mod n 个节点；n 为 3 的倍数时改用 +1 位移，避免与左栏同序。
List<int> pairOrder(int n) {
  if (n <= 1) return [for (var i = 0; i < n; i++) i];
  final step = n % 3 == 0 ? 2 : 3;
  final order = [for (var p = 0; p < n; p++) (p * step + 1) % n];
  return order.toSet().length == n
      ? order
      : [for (var p = 0; p < n; p++) (p + 1) % n];
}

class UnitPairGame extends StatefulWidget {
  const UnitPairGame({super.key, required this.reviews});
  final List<UnitReview> reviews;

  @override
  State<UnitPairGame> createState() => _UnitPairGameState();
}

class _UnitPairGameState extends State<UnitPairGame> {
  int _unit = 0; // reviews 下标
  int? _sel;
  final Set<int> _matched = {};
  final Set<int> _missed = {};
  String _note = '先点左边的知识点，再点右边它对应的说明。';
  bool _done = false;

  UnitReview get _u => widget.reviews[_unit];

  void _start(int unit) => setState(() {
    _unit = unit;
    _sel = null;
    _matched.clear();
    _missed.clear();
    _done = false;
    _note = '先点左边的知识点，再点右边它对应的说明。';
  });

  void _left(int i) {
    if (_matched.contains(i)) return;
    setState(() => _sel = i);
  }

  void _right(int j) {
    final i = _sel;
    if (i == null || _matched.contains(j)) {
      setState(() => _note = '先点左边的知识点。');
      return;
    }
    setState(() {
      if (i == j) {
        _matched.add(i);
        _note = '配对成功：${_u.nodes[i].label}。';
        if (_matched.length == _u.nodes.length) _done = true;
      } else {
        _missed.add(i);
        _note = '不是这一条，再想想「${_u.nodes[i].label}」。';
      }
      _sel = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reviews.isEmpty) return const Center(child: Text('暂无数据'));
    final u = _u;
    final order = pairOrder(u.nodes.length);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Row(
            children: [
              const Text('选单元', style: _text),
              const SizedBox(width: 8),
              for (var k = 0; k < widget.reviews.length; k++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: SizedBox(
                      height: 36,
                      child: _chip(
                        key: Key('pair-unit-${widget.reviews[k].unit}'),
                        label: '${widget.reviews[k].unit}',
                        on: k == _unit,
                        onTap: () => _start(k),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _done
              ? _Done(
                  right: u.nodes.length - _missed.length,
                  total: u.nodes.length,
                  onReplay: () => _start(_unit),
                  learned: [
                    for (final n in u.nodes)
                      SettlementLearnedItem(
                        title: n.label,
                        explanation: n.summary,
                      ),
                  ],
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('${u.title}（${u.page}）· 配对', style: _bold),
                      const SizedBox(height: 4),
                      Text(
                        _note,
                        key: const Key('pair-note'),
                        style: const TextStyle(color: LxColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                for (var i = 0; i < u.nodes.length; i++)
                                  _pairCard(
                                    key: Key('pair-left-$i'),
                                    text: u.nodes[i].label,
                                    bold: true,
                                    selected: _sel == i,
                                    matched: _matched.contains(i),
                                    onTap: () => _left(i),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                for (final j in order)
                                  _pairCard(
                                    key: Key('pair-right-$j'),
                                    text: u.nodes[j].summary,
                                    selected: false,
                                    matched: _matched.contains(j),
                                    onTap: () => _right(j),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _pairCard({
    required Key key,
    required String text,
    required bool selected,
    required bool matched,
    required VoidCallback onTap,
    bool bold = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: matched ? LxColors.correctBg : Colors.white,
          border: Border.all(
            color: matched
                ? LxColors.correct
                : selected
                ? LxColors.brandStart
                : LxColors.tileEdge,
            width: selected || matched ? 3 : 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          matched ? '✓ $text' : text,
          style: TextStyle(
            fontSize: bold ? 15 : 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
            color: LxColors.text,
          ),
        ),
      ),
    ),
  );
}

// ───────────────────────── 单元快速分类 ─────────────────────────

class SortCard {
  const SortCard(this.unit, this.node, this.options);
  final UnitReview unit;
  final ReviewNode node;

  /// 候选单元（含正确项），固定顺序。
  final List<UnitReview> options;
}

/// 每个单元出一张卡（取其第 (序号 mod 节点数) 个知识点），卡片顺序错开，
/// 候选 3 个单元：正确 + 后面第 1、3 个单元，正确项位置随题号轮换。
List<SortCard> buildSortCards(List<UnitReview> reviews) {
  final n = reviews.length;
  if (n == 0) return const [];
  final order = n % 3 == 0
      ? [for (var i = 0; i < n; i++) (i * 2 + 1) % n]
      : [for (var i = 0; i < n; i++) (i * 3) % n];
  final seq = order.toSet().length == n
      ? order
      : [for (var i = 0; i < n; i++) i];
  final k = n < 3 ? n : 3;
  return [
    for (var c = 0; c < n; c++)
      () {
        final u = reviews[seq[c]];
        final node = u.nodes[seq[c] % u.nodes.length];
        final others = <UnitReview>[];
        for (final d in [1, 3, 2, 4, 5, 6]) {
          final o = reviews[(seq[c] + d) % n];
          if (o.unit != u.unit && !others.any((x) => x.unit == o.unit)) {
            others.add(o);
          }
          if (others.length >= k - 1) break;
        }
        final opts = [...others]..insert(c % k, u);
        return SortCard(u, node, opts);
      }(),
  ];
}

class UnitSortGame extends StatefulWidget {
  const UnitSortGame({super.key, required this.reviews});
  final List<UnitReview> reviews;

  @override
  State<UnitSortGame> createState() => _UnitSortGameState();
}

class _UnitSortGameState extends State<UnitSortGame> {
  late List<SortCard> _cards = buildSortCards(widget.reviews);
  int _i = 0;
  int? _picked;
  int _right = 0;
  bool _done = false;

  void _reset() => setState(() {
    _cards = buildSortCards(widget.reviews);
    _i = 0;
    _picked = null;
    _right = 0;
    _done = false;
  });

  void _pick(int unit) {
    if (_picked != null) return;
    setState(() {
      _picked = unit;
      if (unit == _cards[_i].unit.unit) _right++;
    });
  }

  void _next() => setState(() {
    if (_i < _cards.length - 1) {
      _i++;
      _picked = null;
    } else {
      _done = true;
    }
  });

  @override
  Widget build(BuildContext context) {
    if (_cards.isEmpty) return const Center(child: Text('暂无数据'));
    if (_done) {
      return _Done(
        right: _right,
        total: _cards.length,
        onReplay: _reset,
        learned: [
          for (final c in _cards)
            SettlementLearnedItem(
              title: '${c.node.label}（第${c.unit.unit}单元）',
              explanation: c.node.summary,
            ),
        ],
      );
    }
    final c = _cards[_i];
    final picked = _picked;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '快速分类 ${_i + 1}/${_cards.length}：它属于哪一单元？',
                  key: Key('sort-q-$_i'),
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
                const SizedBox(height: 8),
                LxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.node.label,
                        key: const Key('sort-card'),
                        style: _bold,
                      ),
                      const SizedBox(height: 4),
                      Text(c.node.summary, style: _text),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final o in c.options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ChoiceTile(
                      key: Key('sort-opt-${o.unit}'),
                      subject: 'chemistry',
                      label: '第${o.unit}单元 ${o.title}',
                      state: picked == null
                          ? ChoiceState.normal
                          : o.unit == c.unit.unit
                          ? ChoiceState.correct
                          : o.unit == picked
                          ? ChoiceState.selected
                          : ChoiceState.normal,
                      onTap: picked == null ? () => _pick(o.unit) : null,
                    ),
                  ),
                if (picked != null)
                  Text(
                    picked == c.unit.unit
                        ? '对！它在第${c.unit.unit}单元「${c.unit.title}」（${c.unit.page}）。'
                        : '它在第${c.unit.unit}单元「${c.unit.title}」（${c.unit.page}）。',
                    key: const Key('sort-result'),
                    style: _text,
                  ),
              ],
            ),
          ),
        ),
        _bottomNext(
          const Key('sort-next'),
          _i == _cards.length - 1 ? '看结果' : '下一题',
          picked == null ? null : _next,
        ),
      ],
    );
  }
}

Widget _chip({
  required Key key,
  required String label,
  required bool on,
  required VoidCallback onTap,
}) => GestureDetector(
  key: key,
  behavior: HitTestBehavior.opaque,
  onTap: onTap,
  child: Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? LxColors.brandStart : Colors.white,
      border: Border.all(
        color: on ? LxColors.brandEdge : LxColors.tileEdge,
        width: 2,
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: on ? Colors.white : LxColors.text,
      ),
    ),
  ),
);
