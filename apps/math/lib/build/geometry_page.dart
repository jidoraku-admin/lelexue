// 第 5 单元 R4a「线的延伸」练习页（MA-61；MA-197 改版「手电筒与尺子」）。
// 学生拖线两端的手柄（拖不动或用读屏时点「伸出去／收回来」按钮）：停住（端点）或向外延伸（箭头）。
// 旁边的尺子随线变化：线段量得出长度，一端延伸就「量不完」，两端延伸整把尺子变灰。
// 五种玩法按 GeometryItem.mode 切换；界面刷新只靠 setState，不依赖指针抬手（读屏点按同样可玩）。
// 无倒计时、无排名、答错不扣分；反馈只说「哪一端再想想」，不说答案线型。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'geometry_judge.dart';
import 'math_verdict.dart';

String geometryFeedback(
  GeometryItem item, {
  required bool leftExtended,
  required bool rightExtended,
}) {
  final r = judgeGeometry(
    item,
    leftExtended: leftExtended,
    rightExtended: rightExtended,
  );
  if (r.correct) return '摆对啦！';
  if (r.leftWrong && r.rightWrong) return '两端都再想想：它们有端点吗？';
  return r.leftWrong ? '左边这一端再想想。' : '右边这一端再想想。';
}

class GeometryPracticeLoader extends StatelessWidget {
  const GeometryPracticeLoader({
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
              key: Key('geometry-load-error'),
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
        return GeometryPracticePage(
          items: parseGeometryItems(snap.data!),
          groupSize: parseGeometryGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class GeometryPracticePage extends StatefulWidget {
  const GeometryPracticePage({
    super.key,
    required this.items,
    this.groupSize = geometryDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<GeometryItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<GeometryPracticePage> createState() => _GeometryPracticePageState();
}

class _GeometryPracticePageState extends State<GeometryPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  int _wrong = 0;
  String? _feedback;
  // 起始摆法来自数据（MA-197 start）；缺省：要摆线段的题两端都延伸，其余两端都停住（MA-192）。
  late bool _left = widget.items.isEmpty
      ? false
      : widget.items.first.initialLeft;
  late bool _right = widget.items.isEmpty
      ? false
      : widget.items.first.initialRight;
  bool _measured = false;
  final Set<LineKind> _seen = {};
  // claim 题：是否已判断过「说得不对」，进入把图改成说法的阶段。
  bool _fixing = false;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  GeometryItem get _item => widget.items[_index];

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) _noteSeen();
  }

  void _noteSeen() =>
      _seen.add(currentLineKind(leftExtended: _left, rightExtended: _right));

  bool get _canMove =>
      !_solved && (_item.mode != GeometryMode.claim || _fixing);

  void _set(LineEnd end, bool extended) {
    if (!_canMove) return;
    setState(() {
      if (end == LineEnd.left) {
        _left = extended;
      } else {
        _right = extended;
      }
      _noteSeen();
      _checked = false;
      _feedback = null;
    });
  }

  void _toggle(LineEnd end) =>
      _set(end, !(end == LineEnd.left ? _left : _right));

  void _record(GeometryItem item, bool correct) {
    if (_recorded) return;
    _recorded = true;
    _tracker.record(item.knowledgePointId, correct);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  void _fail(String text) {
    _wrong++;
    _feedback = text;
    _checked = true;
  }

  void _check() {
    final item = _item;
    switch (item.mode) {
      case GeometryMode.free:
        final done = freeComplete(_seen);
        if (!done) {
          setState(() {
            _checked = true;
            _feedback =
                '还有没摆出来的：${[for (final k in LineKind.values)
                  if (!_seen.contains(k)) lineKindName[k]].join('、')}。再拖拖手柄试试。';
          });
          return;
        }
        _record(item, true);
        setState(() {
          _checked = true;
          _solved = true;
          _feedback = '三种线你都摆出来啦！';
        });
        return;
      case GeometryMode.measure when !_measured:
        setState(() {
          _checked = true;
          _feedback = '先点「量一量」，看看尺子怎么说。';
        });
        return;
      default:
        break;
    }
    final r = judgeGeometry(item, leftExtended: _left, rightExtended: _right);
    _record(item, r.correct);
    setState(() {
      _checked = true;
      _solved = r.correct;
      if (r.correct) {
        _feedback = item.mode == GeometryMode.claim
            ? '改对啦！图改成了说法里的样子。'
            : '摆对啦！';
      } else {
        _fail(
          geometryFeedback(item, leftExtended: _left, rightExtended: _right),
        );
      }
    });
  }

  /// claim 题：判断说法对不对。
  void _verdict(bool saysRight) {
    final item = _item;
    final holds = claimHolds(item);
    final ok = saysRight == holds;
    _record(item, ok);
    setState(() {
      if (!ok) {
        _fail('再对一对：图上的线和说法里的线一样吗？');
      } else if (holds) {
        _checked = true;
        _solved = true;
        _feedback = '对，图和说法一致。';
      } else {
        _checked = false;
        _fixing = true;
        _feedback = '对，说法和图不一样。把图改成说法里的样子吧。';
      }
    });
  }

  void _measure() => setState(() {
    _measured = true;
    _checked = false;
    _feedback = null;
  });

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _wrong = 0;
      _feedback = null;
      _measured = false;
      _fixing = false;
      _seen.clear();
      if (_index < _count) {
        _left = _item.initialLeft;
        _right = _item.initialRight;
        _noteSeen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'geometry',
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
    final kind = currentLineKind(leftExtended: _left, rightExtended: _right);
    final claim = item.mode == GeometryMode.claim;
    final measureHidden = item.mode == GeometryMode.measure && !_measured;
    return MathPinnedActions(
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('geometry-progress'),
          ),
          const SizedBox(height: 4),
          Text(
            item.prompt,
            key: const Key('geometry-prompt'),
            style: const TextStyle(fontSize: 18),
          ),
        ],
      ),
      content: Column(
        children: [
          _board(),
          const SizedBox(height: 8),
          _ruler(item, measureHidden),
          const SizedBox(height: 8),
          if (!(claim && !_fixing && !_solved))
            Text(
              '现在摆出的是：${lineKindName[kind]}',
              key: const Key('geometry-kind'),
            ),
          if (item.mode == GeometryMode.free)
            Text(
              '已摆出过：${[for (final k in LineKind.values)
                if (_seen.contains(k)) lineKindName[k]].join('、')}（共 ${_seen.length} / 3 种）',
              key: const Key('geometry-seen'),
            ),
          if (item.mode == GeometryMode.reverse)
            Text(
              reverseRecap(item, leftExtended: _left, rightExtended: _right),
              key: const Key('geometry-recap'),
            ),
          if (item.mode == GeometryMode.measure && !_solved)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LxButton.secondary(
                key: const Key('geometry-measure'),
                label: '量一量',
                onPressed: _measure,
              ),
            ),
          const SizedBox(height: 8),
          Column(
            children: [
              LxButton.secondary(
                key: const Key('geometry-left'),
                label: _left ? '左端：延伸（点收回）' : '左端：端点（点延伸）',
                onPressed: _canMove ? () => _toggle(LineEnd.left) : null,
              ),
              const SizedBox(height: 8),
              LxButton.secondary(
                key: const Key('geometry-right'),
                label: _right ? '右端：延伸（点收回）' : '右端：端点（点延伸）',
                onPressed: _canMove ? () => _toggle(LineEnd.right) : null,
              ),
            ],
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: (_solved || _checked)
                  ? MathVerdict(
                      ok: _solved,
                      child: Text(
                        _feedback!,
                        key: const Key('geometry-feedback'),
                      ),
                    )
                  : Text(_feedback!, key: const Key('geometry-feedback')),
            ),
            if (!_solved && _checked && _wrong >= 3 && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('geometry-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              MathEnsureVisible(
                child: LxButton.secondary(
                  key: const Key('geometry-learn'),
                  label: '回去看讲解',
                  onPressed: widget.onBackToLearn,
                ),
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('geometry-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : (claim && !_fixing)
          ? Row(
              children: [
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('geometry-claim-true'),
                    label: '说得对',
                    onPressed: () => _verdict(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('geometry-claim-false'),
                    label: '说得不对',
                    onPressed: () => _verdict(false),
                  ),
                ),
              ],
            )
          : LxButton.primary(
              key: const Key('geometry-check'),
              label: switch (item.mode) {
                GeometryMode.free => '我发现了',
                GeometryMode.claim => '改好了',
                _ => '摆好了',
              },
              onPressed: _check,
            ),
    );
  }

  /// 尺子：线段显示长度；一端延伸读数处是「量不完」；两端都延伸整把尺子变灰。
  Widget _ruler(GeometryItem item, bool hidden) {
    final both = _left && _right;
    final reading = hidden
        ? '？（点「量一量」）'
        : rulerReading(item, leftExtended: _left, rightExtended: _right);
    return Opacity(
      opacity: both ? 0.35 : 1,
      child: Container(
        key: const Key('geometry-ruler'),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3D6),
          border: Border.all(color: const Color(0xFF8A6D1D)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Expanded(
              child: CustomPaint(
                painter: _RulerTicks(),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '尺子读数：$reading',
              key: const Key('geometry-ruler-reading'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  /// 画板：线两端各一个手柄，可左右拖（向外拖延伸、向里拖收回），也可点；
  /// 停住的一端画端点圆点，延伸的一端画箭头并把线画到板边。
  Widget _board() {
    return SizedBox(
      key: const Key('geometry-board'),
      height: 64,
      child: LayoutBuilder(
        builder: (context, box) {
          const inset = 40.0;
          final w = box.maxWidth;
          final l = _left ? 0.0 : inset;
          final r = _right ? 0.0 : inset;
          return Stack(
            children: [
              Positioned(
                left: l,
                right: r,
                top: 30,
                height: 4,
                child: const ColoredBox(color: LxColors.brandAccent),
              ),
              Positioned(
                left: 0,
                top: 8,
                width: inset,
                height: 48,
                child: _handle(LineEnd.left, _left),
              ),
              Positioned(
                left: w - inset,
                top: 8,
                width: inset,
                height: 48,
                child: _handle(LineEnd.right, _right),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _handle(LineEnd end, bool extended) {
    final left = end == LineEnd.left;
    final name = left ? '左端' : '右端';
    final icon = extended
        ? (left ? Icons.arrow_back : Icons.arrow_forward)
        : Icons.circle;
    double acc = 0;
    return Semantics(
      button: true,
      enabled: _canMove,
      label: extended ? '$name手柄，已延伸，点一下收回' : '$name手柄，是端点，点一下延伸',
      onTap: _canMove ? () => _toggle(end) : null,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('geometry-handle-${left ? 'left' : 'right'}'),
        behavior: HitTestBehavior.opaque,
        onTap: _canMove ? () => _toggle(end) : null,
        onHorizontalDragUpdate: _canMove
            ? (d) {
                acc += d.delta.dx;
                // 向外拖＝延伸，向里拖＝收回；越过 12 像素就生效，状态当场刷新。
                final out = left ? -acc : acc;
                if (out > 12) {
                  acc = 0;
                  _set(end, true);
                } else if (out < -12) {
                  acc = 0;
                  _set(end, false);
                }
              }
            : null,
        child: Center(
          child: Icon(
            icon,
            key: Key(
              'geometry-${left ? 'left' : 'right'}-${extended ? 'arrow' : 'dot'}',
            ),
            size: extended ? 32 : 18,
            color: LxColors.brandAccent,
          ),
        ),
      ),
    );
  }
}

/// 尺子上的刻度（每格 1 厘米，示意）。
class _RulerTicks extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF8A6D1D)
      ..strokeWidth = 1.5;
    const n = 12;
    for (var i = 0; i <= n; i++) {
      final x = size.width * i / n;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - (i % 2 == 0 ? 16 : 9)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
