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
  // MA-192：起始摆法不能直接就是答案——要摆线段的题从两端都延伸（直线）开始，
  // 得先把两端都收回；其余题从两端点（线段）开始。
  late bool _left = _startExtended(widget.items.first);
  late bool _right = _startExtended(widget.items.first);

  static bool _startExtended(GeometryItem it) =>
      it.targetKind == LineKind.segment;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  GeometryItem get _item => widget.items[_index];

  void _toggle(LineEnd end) {
    if (_solved) return;
    setState(() {
      if (end == LineEnd.left) {
        _left = !_left;
      } else {
        _right = !_right;
      }
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    final r = judgeGeometry(item, leftExtended: _left, rightExtended: _right);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = r.correct;
      _feedback = geometryFeedback(
        item,
        leftExtended: _left,
        rightExtended: _right,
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
      if (_index < _count) {
        _left = _startExtended(_item);
        _right = _startExtended(_item);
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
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
          const SizedBox(height: 16),
          _board(),
          const SizedBox(height: 8),
          Text('现在摆出的是：${lineKindName[kind]}', key: const Key('geometry-kind')),
          const SizedBox(height: 8),
          Column(
            children: [
              LxButton.secondary(
                key: const Key('geometry-left'),
                label: _left ? '左端：延伸（点收回）' : '左端：端点（点延伸）',
                onPressed: _solved ? null : () => _toggle(LineEnd.left),
              ),
              const SizedBox(height: 8),
              LxButton.secondary(
                key: const Key('geometry-right'),
                label: _right ? '右端：延伸（点收回）' : '右端：端点（点延伸）',
                onPressed: _solved ? null : () => _toggle(LineEnd.right),
              ),
            ],
          ),
          if (_feedback != null) ...[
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
          const SizedBox(height: 12),
          if (_solved)
            LxButton.primary(
              key: const Key('geometry-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          else
            LxButton.primary(
              key: const Key('geometry-check'),
              label: '摆好了',
              onPressed: _check,
            ),
        ],
      ),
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
