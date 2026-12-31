// 第 7 单元 R7「搭配树」练习页（MA-61，T11）。
// 学生逐个点出每一种搭配（两组对象的格子；比赛场次是两队连线），再按「摆好了」。
// 无倒计时、无排名、答错不扣分；反馈只说「还差」或「有不对的」，不说差几种、不说哪种。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'pairing_judge.dart';
import 'math_verdict.dart';

String pairingFeedback(PairingItem item, Set<(int, int)> chosen, {int? total}) {
  final r = judgePairing(item, chosen);
  if (r.correct) {
    if (item.mode == PairingMode.product && total != item.allPairs.length) {
      return total == null
          ? '搭配都配全啦，数一数树上有几根枝，把总数填上。'
          : '搭配配全啦，不过总数不对，再数一数树上的枝。';
    }
    return '一种不漏，数全啦！';
  }
  if (chosen.isEmpty) return '先点一点，配出一种搭配（或连一条线）吧。';
  if (r.invalid > 0) return '有的搭配不太对，再看看。';
  return '还有没摆出来的搭配，按顺序再找找看。';
}

class PairingPracticeLoader extends StatelessWidget {
  const PairingPracticeLoader({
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
              key: Key('pairing-load-error'),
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
        return PairingPracticePage(
          items: parsePairingItems(snap.data!),
          groupSize: parsePairingGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class PairingPracticePage extends StatefulWidget {
  const PairingPracticePage({
    super.key,
    required this.items,
    this.groupSize = pairingDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<PairingItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<PairingPracticePage> createState() => _PairingPracticePageState();
}

class _PairingPracticePageState extends State<PairingPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  final Set<(int, int)> _chosen = {};
  int? _pickA; // 乘法搭配：先点上衣，再点裤子（有帽子再点帽子）
  int? _pickB; // 三组搭配时已点的裤子
  int? _total; // 学生自己数出的总数

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  PairingItem get _item => widget.items[_index];

  void _toggle(int i, int j) {
    if (_solved) return;
    final p = _item.normalize((i, j));
    if (p == null) return;
    setState(() {
      if (!_chosen.remove(p)) _chosen.add(p);
      _checked = false;
      _feedback = null;
    });
  }

  void _pickTop(int i) {
    if (_solved) return;
    setState(() {
      _pickA = _pickA == i ? null : i;
      _pickB = null;
    });
  }

  void _pickBottom(int j) {
    final i = _pickA;
    if (_solved || i == null) return;
    if (_item.groupC.isNotEmpty) {
      setState(() => _pickB = _pickB == j ? null : j);
      return;
    }
    setState(() {
      _chosen.add((i, j)); // 同一套再配一次不重复长枝
      _pickA = null;
      _checked = false;
      _feedback = null;
    });
  }

  void _pickHat(int k) {
    final i = _pickA;
    final j = _pickB;
    if (_solved || i == null || j == null) return;
    setState(() {
      _chosen.add((i, j * _item.groupC.length + k));
      _pickA = null;
      _pickB = null;
      _checked = false;
      _feedback = null;
    });
  }

  void _setTotal(int n) {
    if (_solved) return;
    setState(() {
      _total = _total == n ? null : n;
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final r = judgePairing(item, _chosen);
    final isProduct = item.mode == PairingMode.product;
    final ok = r.correct && (!isProduct || _total == item.allPairs.length);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, ok);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = ok;
      _feedback = pairingFeedback(item, _chosen, total: _total);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _chosen.clear();
      _pickA = null;
      _pickB = null;
      _total = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'pairing',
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
    // MA-141：换题时滚动位置复位（key 随题号变），语义树与画面不错位。
    // 题号与题干固定在上，「摆好了/下一题」固定在下：手机矮屏上数完数不用滚动就能点到。
    return MathPinnedActions(
      key: ValueKey('pairing-scroll-$_index'),
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('pairing-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('pairing-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          // MA-303：说明行和场数跟题干一起固定在上面；答错后反馈滚入可见时，
          // 它们不再被滚到题干下面只露半截（360×640）。
          if (item.mode != PairingMode.product) ...[
            const SizedBox(height: 4),
            Text(
              _pickA == null ? '点一队，再点另一队，连一条线＝比一场。' : '再点另一队，和它连线。',
              key: const Key('pairing-guide'),
            ),
            Text('已连出 ${_chosen.length} 场', key: const Key('pairing-count')),
          ],
        ],
      ),
      content: Column(
        children: [
          if (item.mode == PairingMode.product)
            ..._productBody(item)
          else ...[
            const SizedBox(height: 8),
            _teamGraph(item),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: (_solved || _checked)
                  ? MathVerdict(
                      ok: _solved,
                      child: Text(
                        _feedback!,
                        key: const Key('pairing-feedback'),
                      ),
                    )
                  : Text(_feedback!, key: const Key('pairing-feedback')),
            ),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('pairing-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              MathEnsureVisible(
                child: LxButton.secondary(
                  key: const Key('pairing-learn'),
                  label: '回去看讲解',
                  onPressed: widget.onBackToLearn,
                ),
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('pairing-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : LxButton.primary(
              key: const Key('pairing-check'),
              label: '摆好了',
              onPressed: _check,
            ),
    );
  }

  void _tapTeam(int i) {
    if (_solved) return;
    final first = _pickA;
    if (first == null) {
      setState(() => _pickA = i);
    } else if (first == i) {
      setState(() => _pickA = null);
    } else {
      _toggle(first, i);
      setState(() => _pickA = null);
    }
  }

  /// 各队站成一圈，点两队连一条线；再点同一条线就擦掉。
  Widget _teamGraph(PairingItem item) {
    const side = 260.0;
    const node = 64.0;
    final n = item.groupA.length;
    Offset at(int i) {
      final ang = -math.pi / 2 + 2 * math.pi * i / n;
      const r = (side - node) / 2;
      return Offset(side / 2 + r * math.cos(ang), side / 2 + r * math.sin(ang));
    }

    final lines = <(Offset, Offset)>[
      for (final p in _chosen.map((p) => item.normalize(p)).nonNulls)
        (at(p.$1), at(p.$2)),
    ];
    return SizedBox(
      key: const Key('pairing-graph'),
      width: side,
      height: side,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _LinesPainter(lines))),
          for (var i = 0; i < n; i++)
            Positioned(
              left: at(i).dx - node / 2,
              top: at(i).dy - node / 2,
              width: node,
              height: node,
              child: InkWell(
                key: Key('pairing-team-$i'),
                onTap: () => _tapTeam(i),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _garmentColor(item.groupA[i], i),
                    border: Border.all(
                      width: _pickA == i ? 4 : 1,
                      color: _pickA == i
                          ? const Color(0xFFE65100)
                          : const Color(0xFF616161),
                    ),
                  ),
                  child: Center(
                    // MA-302：字色随底色深浅取黑或白，红/蓝底上也看得清。
                    child: Text(
                      item.groupA[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color:
                            _garmentColor(
                                  item.groupA[i],
                                  i,
                                ).computeLuminance() <
                                0.45
                            ? const Color(0xFFFFFFFF)
                            : const Color(0xDD000000),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _productBody(PairingItem item) {
    final missing = _checked && !_solved
        ? item.allPairs.difference(_chosen)
        : <(int, int)>{};
    final maxTotal = item.allPairs.length + 3;
    final grown = _chosen.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [
      Text(_guide(item), key: const Key('pairing-guide')),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < item.groupA.length; i++)
            _garment(
              Key('pairing-top-$i'),
              item.groupA[i],
              i,
              top: true,
              selected: _pickA == i,
              onTap: () => _pickTop(i),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (var j = 0; j < item.groupB.length; j++)
            _garment(
              Key('pairing-bottom-$j'),
              item.groupB[j],
              j,
              top: false,
              selected: _pickB == j,
              onTap: () => _pickBottom(j),
            ),
        ],
      ),
      if (item.groupC.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var k = 0; k < item.groupC.length; k++)
              _garment(
                Key('pairing-hat-$k'),
                item.groupC[k],
                k,
                top: true,
                hat: true,
                selected: false,
                onTap: () => _pickHat(k),
              ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Text('树上长出 ${_chosen.length} 根枝', key: const Key('pairing-count')),
      const SizedBox(height: 4),
      Column(
        key: const Key('pairing-tree'),
        children: [
          const Icon(Icons.park, size: 36, color: Color(0xFF2E7D32)),
          for (var i = 0; i < item.groupA.length; i++)
            _treeRow(item, i, grown, missing),
        ],
      ),
      const SizedBox(height: 12),
      const Text('一共有几种搭配？数一数树上的枝：'),
      Wrap(
        spacing: 6,
        children: [
          for (var n = 1; n <= maxTotal; n++)
            ChoiceChip(
              key: Key('pairing-total-$n'),
              label: Text('$n'),
              selected: _total == n,
              onSelected: _solved ? null : (_) => _setTotal(n),
            ),
        ],
      ),
    ];
  }

  String _guide(PairingItem item) {
    final n = switch (item.theme) {
      PairingTheme.meal => ('一样主食', '一种饮料'),
      PairingTheme.lunch => ('一样主食', '一样菜'),
      PairingTheme.clothes => ('一件上衣', '一条裤子'),
    };
    if (item.groupC.isNotEmpty) {
      return _pickA == null
          ? '先点${n.$1}，再点${n.$2}，最后点一顶帽子，配成一套。'
          : _pickB == null
          ? '再点${n.$2}。'
          : '最后点一顶帽子，配成一套。';
    }
    return _pickA == null ? '先点${n.$1}，再点${n.$2}，配成一套。' : '再点${n.$2}，和它配成一套。';
  }

  Widget _garment(
    Key key,
    String name,
    int index, {
    required bool top,
    bool hat = false,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: _solved ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border: Border.all(
            width: selected ? 3 : 1,
            color: selected ? const Color(0xFFE65100) : const Color(0xFFBDBDBD),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(56, 56),
              painter: _GarmentPainter(
                top: top,
                hat: hat,
                meal: _item.theme != PairingTheme.clothes,
                dish: _item.theme == PairingTheme.lunch,
                food: name,
                color: _garmentColor(name, index),
              ),
            ),
            Text(name),
          ],
        ),
      ),
    );
  }

  /// 树的一层：树干连到第 i 个第一组对象，再分出它的枝（一枝一套）。
  Widget _treeRow(
    PairingItem item,
    int i,
    List<(int, int)> grown,
    Set<(int, int)> missing,
  ) {
    final meal = item.theme != PairingTheme.clothes;
    final dish = item.theme == PairingTheme.lunch;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Text('├─')),
          CustomPaint(
            size: const Size(28, 28),
            painter: _GarmentPainter(
              top: true,
              meal: meal,
              dish: dish,
              food: item.groupA[i],
              color: _garmentColor(item.groupA[i], i),
            ),
          ),
          const ExcludeSemantics(child: Text('─┬')),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in grown.where((p) => p.$1 == i))
                  _branch(item, p, grown: true),
                for (final p in missing.where((p) => p.$1 == i))
                  _branch(item, p, grown: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _branch(PairingItem item, (int, int) p, {required bool grown}) {
    final a = item.groupA[p.$1];
    final b = item.groupB[item.bottomOf(p.$2)];
    final hatIdx = item.groupC.isEmpty ? null : item.hatOf(p.$2);
    final meal = item.theme != PairingTheme.clothes;
    final dish = item.theme == PairingTheme.lunch;
    return Container(
      key: Key('pairing-branch-${p.$1}-${p.$2}${grown ? '' : '-missing'}'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border.all(
          color: grown ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
          width: grown ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          grown
              ? const Icon(Icons.eco, size: 20, color: Color(0xFF2E7D32))
              : const Text('？'),
          CustomPaint(
            size: const Size(24, 24),
            painter: _GarmentPainter(
              top: true,
              meal: meal,
              dish: dish,
              food: a,
              color: _garmentColor(a, p.$1),
            ),
          ),
          CustomPaint(
            size: const Size(24, 24),
            painter: _GarmentPainter(
              top: false,
              meal: meal,
              dish: dish,
              color: _garmentColor(b, item.bottomOf(p.$2)),
            ),
          ),
          if (hatIdx != null)
            CustomPaint(
              size: const Size(24, 24),
              painter: _GarmentPainter(
                top: true,
                hat: true,
                color: _garmentColor(item.groupC[hatIdx], hatIdx),
              ),
            ),
          if (!grown) const Text(' 这套还没配'),
        ],
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter(this.lines);
  final List<(Offset, Offset)> lines;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = 3;
    for (final l in lines) {
      canvas.drawLine(l.$1, l.$2, paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => true;
}

/// 按名字里的颜色字取色；取不到就按序号轮换。
Color _garmentColor(String name, int index) {
  const byWord = {
    '红': Color(0xFFE53935),
    '白': Color(0xFFEEEEEE),
    '黄': Color(0xFFFDD835),
    '黑': Color(0xFF424242),
    '蓝': Color(0xFF1E88E5),
    '绿': Color(0xFF43A047),
  };
  for (final e in byWord.entries) {
    if (name.contains(e.key)) return e.value;
  }
  const fallback = [
    Color(0xFFFB8C00),
    Color(0xFF8E24AA),
    Color(0xFF00ACC1),
    Color(0xFF6D4C41),
  ];
  return fallback[index % fallback.length];
}

/// 原创卡通上衣 / 裤子。
class _GarmentPainter extends CustomPainter {
  _GarmentPainter({
    required this.top,
    required this.color,
    this.hat = false,
    this.meal = false,
    this.dish = false,
    this.food = '',
  });
  final bool meal;

  /// 主食名：面包、米饭、面条各画各的样子，不再都是同一只碗（MA-308）。
  final String food;

  /// 主食×菜：第二组画盘子而不是杯子。
  final bool dish;
  final bool top;
  final bool hat;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = const Color(0xFF616161)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path();
    if (meal && top && food.contains('面包')) {
      // 面包：圆顶长条，顶上两道刀口
      path
        ..moveTo(w * .08, h * .85)
        ..lineTo(w * .08, h * .50)
        ..quadraticBezierTo(w * .08, h * .18, w * .50, h * .18)
        ..quadraticBezierTo(w * .92, h * .18, w * .92, h * .50)
        ..lineTo(w * .92, h * .85)
        ..close();
    } else if (meal && top) {
      // 碗：半圆加碗沿
      path
        ..moveTo(w * .08, h * .40)
        ..lineTo(w * .92, h * .40)
        ..quadraticBezierTo(w * .90, h * .90, w * .50, h * .90)
        ..quadraticBezierTo(w * .10, h * .90, w * .08, h * .40)
        ..close();
    } else if (meal && dish) {
      // 盘：椭圆盘加内圈
      path
        ..addOval(Rect.fromLTRB(w * .06, h * .30, w * .94, h * .85))
        ..addOval(Rect.fromLTRB(w * .22, h * .42, w * .78, h * .72));
    } else if (meal) {
      // 杯：上宽下窄加杯把
      path
        ..moveTo(w * .22, h * .15)
        ..lineTo(w * .74, h * .15)
        ..lineTo(w * .66, h * .90)
        ..lineTo(w * .30, h * .90)
        ..close()
        ..addOval(Rect.fromLTRB(w * .70, h * .28, w * .92, h * .55));
    } else if (hat) {
      path
        ..moveTo(w * .22, h * .62)
        ..quadraticBezierTo(w * .22, h * .15, w * .5, h * .15)
        ..quadraticBezierTo(w * .78, h * .15, w * .78, h * .62)
        ..close()
        ..addRect(Rect.fromLTRB(w * .08, h * .62, w * .92, h * .74));
    } else if (top) {
      path
        ..moveTo(w * .30, h * .10)
        ..lineTo(w * .10, h * .30)
        ..lineTo(w * .20, h * .45)
        ..lineTo(w * .28, h * .38)
        ..lineTo(w * .28, h * .92)
        ..lineTo(w * .72, h * .92)
        ..lineTo(w * .72, h * .38)
        ..lineTo(w * .80, h * .45)
        ..lineTo(w * .90, h * .30)
        ..lineTo(w * .70, h * .10)
        ..quadraticBezierTo(w * .5, h * .25, w * .30, h * .10)
        ..close();
    } else {
      path
        ..moveTo(w * .22, h * .08)
        ..lineTo(w * .78, h * .08)
        ..lineTo(w * .84, h * .92)
        ..lineTo(w * .56, h * .92)
        ..lineTo(w * .50, h * .40)
        ..lineTo(w * .44, h * .92)
        ..lineTo(w * .16, h * .92)
        ..close();
    }
    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);
    if (meal && top) {
      final mark = Paint()
        ..color = const Color(0xFF616161)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      if (food.contains('面包')) {
        canvas
          ..drawLine(Offset(w * .35, h * .30), Offset(w * .42, h * .50), mark)
          ..drawLine(Offset(w * .55, h * .28), Offset(w * .62, h * .48), mark);
      } else if (food.contains('面条')) {
        // 碗口上冒出几根弯弯的面条
        for (final dx in [.30, .48, .66]) {
          canvas.drawPath(
            Path()
              ..moveTo(w * dx, h * .40)
              ..quadraticBezierTo(w * (dx + .08), h * .28, w * dx, h * .16),
            mark,
          );
        }
      } else if (food.contains('米饭')) {
        // 碗口堆起一小丘白米饭
        canvas.drawPath(
          Path()
            ..moveTo(w * .16, h * .40)
            ..quadraticBezierTo(w * .50, h * .02, w * .84, h * .40)
            ..close(),
          Paint()..color = const Color(0xFFFFFFFF),
        );
        canvas.drawPath(
          Path()
            ..moveTo(w * .16, h * .40)
            ..quadraticBezierTo(w * .50, h * .02, w * .84, h * .40),
          mark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GarmentPainter old) =>
      old.top != top ||
      old.hat != hat ||
      old.meal != meal ||
      old.dish != dish ||
      old.food != food ||
      old.color != color;
}
