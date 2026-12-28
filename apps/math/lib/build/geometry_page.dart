// 第 5 单元 R4a「线的延伸」练习页（MA-61；MA-197 改版为「手电筒与尺子」）。
// 学生点按线两端的按钮：停住（端点）或向外延伸（箭头），旁边的小尺子随线变化。
// 一组 5 题 5 种操作：自由试、按情景摆、能量的、逆向收回、判断并改正。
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
  String? _note; // reverse 题：复述学生的操作
  bool _measured = false; // measure 题：点过「量一量」
  bool _claimOpen = true; // claim 题：还在判断对错（false＝进入改正）
  late bool _left;
  late bool _right;
  final Set<LineKind> _seen = {}; // free 题：已摆出过的线型

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) _resetItem();
  }

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  GeometryItem get _item => widget.items[_index];

  void _resetItem() {
    final s = _item.startState;
    _left = s.left;
    _right = s.right;
    _recorded = false;
    _solved = false;
    _checked = false;
    _feedback = null;
    _note = null;
    _measured = false;
    _claimOpen = true;
    _seen
      ..clear()
      ..add(currentLineKind(leftExtended: _left, rightExtended: _right));
  }

  bool get _canMove =>
      !_solved && (_item.mode != GeometryMode.claim || !_claimOpen);

  void _toggle(LineEnd end) {
    if (!_canMove) return;
    final pl = _left, pr = _right;
    setState(() {
      if (end == LineEnd.left) {
        _left = !_left;
      } else {
        _right = !_right;
      }
      _checked = false;
      _feedback = null;
      _seen.add(currentLineKind(leftExtended: _left, rightExtended: _right));
      if (_item.mode == GeometryMode.reverse) {
        _note = retractNote(
          prevLeft: pl,
          prevRight: pr,
          left: _left,
          right: _right,
        );
      }
    });
  }

  void _record(GeometryItem item, bool correct) {
    if (_recorded) return;
    _recorded = true;
    _tracker.record(item.knowledgePointId, correct);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  void _check() {
    final item = _item;
    if (item.mode == GeometryMode.free) {
      if (_seen.length < 3) return;
      _record(item, true);
      setState(() {
        _checked = true;
        _solved = true;
        _feedback = '你发现啦：两头都停住是线段，一头延伸是射线，两头都延伸是直线。';
      });
      return;
    }
    final r = judgeGeometry(item, leftExtended: _left, rightExtended: _right);
    _record(item, r.correct);
    setState(() {
      _checked = true;
      _solved = r.correct;
      _feedback = r.correct && item.mode == GeometryMode.claim
          ? '改对啦！说法要和图一致：${item.claim}'
          : geometryFeedback(item, leftExtended: _left, rightExtended: _right);
    });
  }

  /// claim 题：学生判断说法对或错（第一次判断记入掌握度）。
  void _verdict(bool saidTrue) {
    final item = _item;
    final holds = claimHolds(item);
    final ok = saidTrue == holds;
    _record(item, ok);
    setState(() {
      _checked = true;
      if (!ok) {
        _feedback = saidTrue
            ? '再对着图看一看：线的两头，和说法说的一样吗？'
            : '再读一读说法：它说的和图上的线有哪里不同？';
        return;
      }
      if (holds) {
        _solved = true;
        _feedback = '对！这条线是${lineKindName[item.targetKind]}，说法没错。';
      } else {
        _claimOpen = false;
        _feedback = '说法和图不一样。把线改成说法说的样子吧。';
      }
    });
  }

  void _next() {
    setState(() {
      _index++;
      if (_index < _count) _resetItem();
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
    final claimJudging =
        item.mode == GeometryMode.claim && _claimOpen && !_solved;
    return MathPinnedActions(
      horizontal: 16,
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
          if (item.mode == GeometryMode.claim)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '同学说：${item.claim}',
                key: const Key('geometry-claim'),
                style: const TextStyle(fontSize: 18),
              ),
            ),
        ],
      ),
      content: Column(
        children: [
          Semantics(
            label:
                '现在摆出的是${lineKindName[kind]}：'
                '左端${_left ? '向外延伸' : '是端点'}，'
                '右端${_right ? '向外延伸' : '是端点'}',
            child: _board(),
          ),
          const SizedBox(height: 8),
          _ruler(kind),
          const SizedBox(height: 8),
          Text('现在摆出的是：${lineKindName[kind]}', key: const Key('geometry-kind')),
          if (item.mode == GeometryMode.free)
            Text(
              '已摆出 ${_seen.length} / 3 种',
              key: const Key('geometry-free-progress'),
            ),
          if (item.mode == GeometryMode.measure)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LxButton.secondary(
                key: const Key('geometry-measure'),
                label: '量一量',
                onPressed: () => setState(() => _measured = true),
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
          if (_note != null) ...[
            const SizedBox(height: 8),
            Text(_note!, key: const Key('geometry-note')),
          ],
          if (_feedback != null)
            MathEnsureVisible(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Text(_feedback!, key: const Key('geometry-feedback')),
                  if (!_solved && _checked && item.hint != null)
                    Text('视视提示：${item.hint}', key: const Key('geometry-hint')),
                  if (!_solved && _checked && widget.onBackToLearn != null)
                    LxButton.secondary(
                      key: const Key('geometry-learn'),
                      label: '回去看讲解',
                      onPressed: widget.onBackToLearn,
                    ),
                ],
              ),
            ),
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('geometry-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : claimJudging
          ? Row(
              children: [
                Expanded(
                  child: LxButton.primary(
                    key: const Key('geometry-claim-true'),
                    label: '说得对',
                    onPressed: () => _verdict(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.primary(
                    key: const Key('geometry-claim-false'),
                    label: '说得不对',
                    onPressed: () => _verdict(false),
                  ),
                ),
              ],
            )
          : LxButton.primary(
              key: const Key('geometry-check'),
              label: item.mode == GeometryMode.free ? '我发现了' : '摆好了',
              onPressed: item.mode == GeometryMode.free && _seen.length < 3
                  ? null
                  : _check,
            ),
    );
  }

  /// 小尺子：线段显示长度；射线读数「量不完」；直线整把变灰。
  Widget _ruler(LineKind kind) {
    final item = _item;
    final hidden = item.mode == GeometryMode.measure && !_measured;
    final String reading;
    if (hidden) {
      reading = '？';
    } else if (kind == LineKind.segment) {
      reading = '${item.lengthCm} 厘米';
    } else {
      reading = '量不完';
    }
    final grey = !hidden && kind == LineKind.line;
    final color = grey ? Colors.grey : LxColors.brandAccent;
    return Row(
      key: Key('geometry-ruler${grey ? '-grey' : ''}'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.straighten, color: color),
        const SizedBox(width: 8),
        Text(
          '尺子：$reading',
          key: const Key('geometry-ruler-reading'),
          style: TextStyle(color: color),
        ),
      ],
    );
  }

  /// 画板：中间一段实线；停住的一端画端点圆点，延伸的一端画箭头。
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
    final icon = extended
        ? (left ? Icons.arrow_back : Icons.arrow_forward)
        : Icons.circle;
    return Icon(
      icon,
      key: Key(
        'geometry-${left ? 'left' : 'right'}-${extended ? 'arrow' : 'dot'}',
      ),
      size: extended ? 32 : 16,
      color: LxColors.brandAccent,
    );
  }
}
