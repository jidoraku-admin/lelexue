// 第 3 单元 R3b「天平称重」练习页（MA-61）。
// 物体放左盘，学生把砝码拖到右盘（点一下也行），天平随砝码增减当场倾斜；平衡后点「称好了」。
// 无倒计时、无排名、答错不扣分；反馈只说「重了／轻了」，不给物体质量与换算结果。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'measure_judge.dart';

/// 答错提示：只说方向。
String massFeedback(MassItem item, List<int> weights) {
  if (weights.isEmpty) return '先放几块砝码试试吧。';
  if (weights.any((w) => !item.weightSteps.contains(w))) {
    return '这一题的砝码不能这样选哦。';
  }
  final r = judgeMass(item, weights);
  if (r.correct) return '平衡啦！这一次称得正好。';
  if (weights.length > measureMaxPieces) return '托盘放不下这么多砝码，换大一点的砝码试试。';
  return r.tilt == BalanceTilt.objectHeavier
      ? '物体还重一些，砝码轻了，再加一点。'
      : '砝码重了，物体比它轻，拿下一点。';
}

class MassPracticeLoader extends StatelessWidget {
  const MassPracticeLoader({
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
              key: Key('measure-load-error'),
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
        return MassPracticePage(
          items: parseMassItems(snap.data!),
          groupSize: parseMassGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class MassPracticePage extends StatefulWidget {
  const MassPracticePage({
    super.key,
    required this.items,
    this.groupSize = measureDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<MassItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（不累七条第 5 条）。
  final VoidCallback? onBackToLearn;

  @override
  State<MassPracticePage> createState() => _MassPracticePageState();
}

class _MassPracticePageState extends State<MassPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  final List<int> _pan = [];

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  MassItem get _item => widget.items[_index];

  void _add(int g) {
    if (_solved || _pan.length >= measureMaxPieces) return;
    setState(() {
      _pan.add(g);
      _checked = false;
      _feedback = null;
    });
  }

  void _removeAt(int i) {
    if (_solved) return;
    setState(() {
      _pan.removeAt(i);
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final r = judgeMass(item, _pan);
    if (_pan.isNotEmpty && !_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = _pan.isNotEmpty;
      _solved = r.correct;
      _feedback = massFeedback(item, _pan);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _pan.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'measure',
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
    final tilt = judgeMass(item, _pan).tilt;
    return MathPinnedActions(
      content: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('measure-progress'),
          ),
          SizedBox(height: _compact ? 4 : 8),
          Text(
            item.prompt,
            key: const Key('measure-prompt'),
            style: TextStyle(fontSize: _compact ? 18 : 20),
          ),
          SizedBox(height: _compact ? 6 : 12),
          _balance(
            item,
            tilt,
            _pan.fold<int>(0, (a, b) => a + b) - item.objectG,
          ),
          if (_solved)
            Text(
              '平衡了：${item.objectName} = ${massLabel(item.objectG)}',
              key: const Key('measure-balanced-mass'),
            ),
          SizedBox(height: _compact ? 6 : 12),
          const Text('砝码：拖进右盘，或点一下放进去'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final g in item.weightSteps)
                _weightChip(g, enabled: !_solved),
            ],
          ),
          const SizedBox(height: 8),
          // 提示区固定高度：出现提示时下面的按钮不动（MA-111）。
          // 最小高度：内容少时按钮位置不动；内容多（✗+提示+回去看讲解）时向下撑开，
          // 内容区本身可滚，不被固定栏压住（MA-305，360 宽实测）。
          ConstrainedBox(
            key: const Key('measure-feedback-area'),
            constraints: BoxConstraints(minHeight: _compact ? 76 : 150),
            child: Column(
              children: [
                if (_feedback != null) ...[
                  Text(_feedback!, key: const Key('measure-feedback')),
                  if (!_solved && _checked && item.hint != null)
                    Text('视视提示：${item.hint}', key: const Key('measure-hint')),
                  if (!_solved && _checked && widget.onBackToLearn != null)
                    LxButton.secondary(
                      key: const Key('measure-learn'),
                      label: '回去看讲解',
                      onPressed: widget.onBackToLearn,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('measure-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : Row(
              children: [
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('measure-clear'),
                    label: '清空右盘',
                    onPressed: () => setState(() {
                      _pan.clear();
                      _checked = false;
                      _feedback = null;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.primary(
                    key: const Key('measure-check'),
                    label: '称好了',
                    onPressed: _check,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _balance(MassItem item, BalanceTilt tilt, int diffG) {
    // 倾斜随差距变化：差得越多歪得越明显，差一点也看得出（最小 0.15，最大 0.35 弧度）。
    final mag = (0.15 + 0.5 * diffG.abs() / item.objectG).clamp(0.15, 0.35);
    final angle = switch (tilt) {
      BalanceTilt.level => 0.0,
      BalanceTilt.objectHeavier => -mag,
      BalanceTilt.weightsHeavier => mag,
    };
    final left = Column(
      children: [
        LxCard(
          key: const Key('measure-object'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.objectName),
              const Text(
                '质量未知',
                key: Key('measure-unknown'),
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        const Text('左盘'),
      ],
    );
    final right = DragTarget<int>(
      onWillAcceptWithDetails: (d) =>
          !_solved && _pan.length < measureMaxPieces,
      onAcceptWithDetails: (d) => _add(d.data),
      builder: (context, candidate, rejected) => LxCard(
        key: const Key('measure-pan'),
        outlineColor: candidate.isNotEmpty ? LxColors.brandAccent : null,
        child: SizedBox(
          height: _panH,
          child: ClipRect(
            // 砝码再多也只被裁掉，不撑高盘子（按钮位置不动）。
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_pan.isEmpty) const Text('右盘：空'),
                  if (_pan.isNotEmpty)
                    Text(
                      '右盘合计：${massLabel(_pan.fold<int>(0, (a, b) => a + b))}',
                      key: const Key('measure-pan-total'),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      // 同样的砝码合并成「100 克 ×8」，砝码再多也放得下、不被裁。
                      for (final g in _panGroups())
                        GestureDetector(
                          key: Key('measure-pan-${g.firstIndex}'),
                          onTap: () => _removeAt(g.lastIndex),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: LxColors.explainBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              g.count == 1
                                  ? massLabel(g.g)
                                  : '${massLabel(g.g)} ×${g.count}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // 盘子只做上下错位表示倾斜，盘上文字始终水平（MA-110）；
    // 盘面写明「平衡时 左盘 = 右盘合计」，学生靠右盘已知砝码总和推出答案，不靠猜。
    final shift = angle / 0.35 * _maxDrop;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '天平平衡时：左盘质量 = 右盘砝码合计',
            key: const Key('measure-rule'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '问：左盘的${item.objectName}是多少？',
            key: const Key('measure-question'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        // 横梁区高度固定：砝码增减、倾斜变化都不挪动下面的按钮（MA-111）。
        // 左右盘随横梁上下错位，横梁用线画出，盘上文字始终水平（MA-110）。
        SizedBox(
          key: const Key('measure-beam'),
          height: _beamAreaH,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: shift),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeInOut,
                builder: (context, v, _) {
                  final leftTop = _maxDrop + (v < 0 ? -v : 0.0);
                  final rightTop = _maxDrop + (v > 0 ? v : 0.0);
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BeamPainter(
                            leftY: leftTop,
                            rightY: rightTop,
                            color: LxColors.textSecondary,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        width: w * 0.5 - 14,
                        top: leftTop + _hang,
                        child: Center(child: left),
                      ),
                      Positioned(
                        left: w * 0.5 + 10,
                        width: w * 0.5 - 14,
                        top: rightTop + _hang,
                        child: Center(child: right),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// 右盘按克数合并：克数、个数、第一个和最后一个的下标。
  List<({int g, int count, int firstIndex, int lastIndex})> _panGroups() {
    final out = <({int g, int count, int firstIndex, int lastIndex})>[];
    final seen = <int>{};
    for (final g in _pan) {
      if (!seen.add(g)) continue;
      final idx = [
        for (var i = 0; i < _pan.length; i++)
          if (_pan[i] == g) i,
      ];
      out.add((
        g: g,
        count: idx.length,
        firstIndex: idx.first,
        lastIndex: idx.last,
      ));
    }
    return out;
  }

  double get _maxDrop => _compact ? 26 : 36;
  // MA-300：矮屏（360×640）上天平和提示区收矮，砝码行不再被底部按钮盖住。
  bool get _compact => MediaQuery.sizeOf(context).height < 700;
  double get _panH => _compact ? 84 : 150;
  double get _beamAreaH => _maxDrop * 2 + _panH + 48 + _hang;
  // 横梁端点与盘子之间留出吊线，盘子不再盖住横梁。
  static const double _hang = 16;

  Widget _weightChip(int g, {required bool enabled}) {
    final chip = LxCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: enabled ? LxColors.explainBg : LxColors.background,
      child: Text(massLabel(g), style: const TextStyle(fontSize: 18)),
    );
    if (!enabled) {
      return KeyedSubtree(key: Key('measure-weight-$g'), child: chip);
    }
    return Draggable<int>(
      key: Key('measure-weight-$g'),
      data: g,
      affinity: Axis.vertical,
      feedback: Material(type: MaterialType.transparency, child: chip),
      childWhenDragging: Opacity(opacity: 0.4, child: chip),
      child: GestureDetector(onTap: () => _add(g), child: chip),
    );
  }
}

/// 横梁：连接左右盘顶部中心，中间一根立柱和底座。
class _BeamPainter extends CustomPainter {
  const _BeamPainter({
    required this.leftY,
    required this.rightY,
    required this.color,
  });

  final double leftY;
  final double rightY;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final l = Offset(size.width * 0.25, leftY);
    final r = Offset(size.width * 0.75, rightY);
    canvas.drawLine(l, r, p);
    final thin = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(l, l.translate(0, 16), thin);
    canvas.drawLine(r, r.translate(0, 16), thin);
    final mid = Offset(size.width * 0.5, (leftY + rightY) / 2);
    canvas.drawLine(mid, Offset(mid.dx, size.height - 4), p);
    canvas.drawLine(
      Offset(mid.dx - 30, size.height - 4),
      Offset(mid.dx + 30, size.height - 4),
      p,
    );
  }

  @override
  bool shouldRepaint(_BeamPainter o) =>
      o.leftY != leftY || o.rightY != rightY || o.color != color;
}
