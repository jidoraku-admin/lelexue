// 第 5 单元 R4a「线的延伸」练习页（MA-61）。
// 学生点按线两端的手柄：停住（端点）或向外延伸（箭头），摆出目标线型。
// 无倒计时、无排名、答错不扣分；反馈只说「哪一端再想想」，不说答案线型。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'math_settlement.dart';
import 'geometry_judge.dart';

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
  String? _feedback;
  int _attempts = 0;
  // MA-197：自由试要摆出过的线型；量一量是否点过；claim 题是否已判「说法不对」；
  // 最近一次手柄动作的复述。
  final Set<LineKind> _seen = {};
  bool _measured = false;
  bool _claimRejected = false;
  String? _action;
  late bool _left = widget.items.first.start.left;
  late bool _right = widget.items.first.start.right;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  GeometryItem get _item => widget.items[_index];

  /// claim 题在「判断」阶段：先选说法对不对，线还不能动。
  bool get _judging =>
      _item.mode == GeometryMode.claim && !_claimRejected && !_solved;

  void _toggle(LineEnd end) {
    if (_solved || _judging) return;
    setState(() {
      if (end == LineEnd.left) {
        _left = !_left;
      } else {
        _right = !_right;
      }
      _seen.add(currentLineKind(leftExtended: _left, rightExtended: _right));
      _action = endActionSentence(
        end,
        extended: end == LineEnd.left ? _left : _right,
      );
      _checked = false;
      _feedback = null;
    });
  }

  /// 往外拖＝伸出去，往里拖＝收回来；拖不动时用按钮。
  void _drag(LineEnd end, double dx) {
    if (dx.abs() < 12) return;
    final outward = end == LineEnd.left ? dx < 0 : dx > 0;
    final cur = end == LineEnd.left ? _left : _right;
    if (outward != cur) _toggle(end);
  }

  void _record(bool correct) {
    if (_recorded) return;
    _recorded = true;
    _tracker.record(_item.knowledgePointId, correct);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  void _wrong(String text) {
    _attempts++;
    _feedback = text;
    _checked = true;
  }

  void _measure() => setState(() {
    _measured = true;
    _feedback = null;
  });

  void _judgeClaim(bool saysTrue) {
    final item = _item;
    final ok = saysTrue == claimIsTrue(item);
    _record(ok);
    setState(() {
      if (ok && saysTrue) {
        _solved = true;
        _checked = true;
        _feedback = '判断对啦！${item.claim}';
      } else if (ok) {
        _claimRejected = true;
        _feedback = '没错，说法不对。请把线改成说法说的样子。';
        _checked = false;
      } else {
        _wrong(saysTrue ? '再看看图上的两端，和说法一样吗？' : '再读读说法，图上的线真的不一样吗？');
      }
    });
  }

  void _check() {
    final item = _item;
    if (item.mode == GeometryMode.free) {
      final done = _seen.length == LineKind.values.length;
      setState(() {
        _checked = true;
        _solved = done;
        if (done) {
          _record(true);
          _feedback = '三种线你都摆出来啦！';
        } else {
          _feedback = '还有线型没摆出来，再拖拖手柄试试。';
        }
      });
      return;
    }
    if (item.mode == GeometryMode.measure && !_measured) {
      setState(() => _feedback = '先点「量一量」，看看尺子怎么说。');
      return;
    }
    final r = judgeGeometry(item, leftExtended: _left, rightExtended: _right);
    _record(r.correct);
    setState(() {
      _checked = true;
      _solved = r.correct;
      if (r.correct) {
        _feedback = item.mode == GeometryMode.claim
            ? '改对啦！${item.claim}'
            : '摆对啦！';
      } else {
        _wrong(
          geometryFeedback(item, leftExtended: _left, rightExtended: _right),
        );
      }
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      _attempts = 0;
      _seen.clear();
      _measured = false;
      _claimRejected = false;
      _action = null;
      if (_index < _count) {
        _left = _item.start.left;
        _right = _item.start.right;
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
        onBack: widget.onBackToLearn,
      );
    }
    final item = _item;
    final kind = currentLineKind(leftExtended: _left, rightExtended: _right);
    final rulerShown = item.mode != GeometryMode.measure || _measured;
    return MathPinnedActions(
      key: ValueKey('geometry-q$_index'),
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('geometry-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('geometry-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          if (item.mode == GeometryMode.claim && item.claim != null) ...[
            const SizedBox(height: 8),
            Text(
              '说法：${item.claim}',
              key: const Key('geometry-claim'),
              style: const TextStyle(fontSize: 18),
            ),
          ],
        ],
      ),
      content: Column(
        children: [
          _board(),
          const SizedBox(height: 8),
          Text('现在摆出的是：${lineKindName[kind]}', key: const Key('geometry-kind')),
          const SizedBox(height: 8),
          _ruler(item, kind, rulerShown),
          if (_action != null && item.mode == GeometryMode.reverse) ...[
            const SizedBox(height: 8),
            Text(_action!, key: const Key('geometry-action')),
          ],
          const SizedBox(height: 12),
          if (!_judging) ...[
            _endButton(LineEnd.left),
            const SizedBox(height: 8),
            _endButton(LineEnd.right),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: Text(_feedback!, key: const Key('geometry-feedback')),
            ),
            if (!_solved && _attempts >= 3 && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('geometry-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('geometry-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
        ],
      ),
      actions: _actions(item),
    );
  }

  Widget _actions(GeometryItem item) {
    if (_solved) {
      return LxButton.primary(
        key: const Key('geometry-next'),
        onPressed: _next,
        label: _index + 1 < _count ? '下一题' : '完成',
      );
    }
    if (_judging) {
      return Row(
        children: [
          Expanded(
            child: LxButton.secondary(
              key: const Key('geometry-claim-true'),
              label: '说法对',
              onPressed: () => _judgeClaim(true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LxButton.secondary(
              key: const Key('geometry-claim-false'),
              label: '说法不对',
              onPressed: () => _judgeClaim(false),
            ),
          ),
        ],
      );
    }
    final measure = item.mode == GeometryMode.measure;
    return Row(
      children: [
        if (measure) ...[
          Expanded(
            child: LxButton.secondary(
              key: const Key('geometry-measure'),
              label: '量一量',
              onPressed: _measure,
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: LxButton.primary(
            key: const Key('geometry-check'),
            label: item.mode == GeometryMode.free ? '我发现了' : '摆好了',
            onPressed: _check,
          ),
        ),
      ],
    );
  }

  /// LxButton 的语义节点屏蔽了子树且没有 onTap，读屏的「双击」触发不了；
  /// 这里在外层补一个可点按的语义（共通组件的缺口已在 #8148 提出）。
  Widget _tappable(VoidCallback? onTap, Widget child) =>
      Semantics(onTap: onTap, child: child);

  /// 每一端一个按钮（读屏与拖不动时用）。
  Widget _endButton(LineEnd end) {
    final left = end == LineEnd.left;
    final ext = left ? _left : _right;
    final name = left ? '左端' : '右端';
    return _tappable(
      _solved ? null : () => _toggle(end),
      LxButton.secondary(
        key: Key(left ? 'geometry-left' : 'geometry-right'),
        label: ext ? '$name：收回来' : '$name：伸出去',
        onPressed: _solved ? null : () => _toggle(end),
      ),
    );
  }

  /// 尺子：线段显示长度，射线读数「量不完」，直线整把变灰。
  Widget _ruler(GeometryItem item, LineKind kind, bool shown) {
    final text = shown
        ? '尺子：${rulerReading(kind, item.lengthCm)}'
        : '尺子：点「量一量」看读数';
    final grey = shown && kind == LineKind.line;
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Container(
        key: Key(
          shown ? 'geometry-ruler-${kind.name}' : 'geometry-ruler-hidden',
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: grey ? const Color(0xFFE0E0E0) : const Color(0xFFFFF3D6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          key: const Key('geometry-ruler'),
          style: TextStyle(color: grey ? const Color(0xFF757575) : null),
        ),
      ),
    );
  }

  /// 画板：中间一段实线；停住的一端画端点圆点，延伸的一端画箭头；
  /// 手柄可拖（往外伸、往里收），也可点按。
  Widget _board() {
    return SizedBox(
      key: const Key('geometry-board'),
      height: 56,
      child: Row(
        children: [
          _end(LineEnd.left, _left),
          const Expanded(
            child: SizedBox(
              height: 4,
              child: ColoredBox(color: LxColors.brandAccent),
            ),
          ),
          _end(LineEnd.right, _right),
        ],
      ),
    );
  }

  Widget _end(LineEnd end, bool extended) {
    final left = end == LineEnd.left;
    final side = left ? 'left' : 'right';
    final icon = extended
        ? (left ? Icons.arrow_back : Icons.arrow_forward)
        : Icons.circle;
    double dragged = 0;
    return GestureDetector(
      key: Key('geometry-handle-$side'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => dragged += d.delta.dx,
      onHorizontalDragEnd: (_) {
        _drag(end, dragged);
        dragged = 0;
      },
      child: SizedBox(
        width: 44,
        height: 56,
        child: Icon(
          icon,
          key: Key('geometry-$side-${extended ? 'arrow' : 'dot'}'),
          size: extended ? 32 : 16,
          color: LxColors.brandAccent,
        ),
      ),
    );
  }
}
