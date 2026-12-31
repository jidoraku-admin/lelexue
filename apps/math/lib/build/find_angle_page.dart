// 第 5 单元 R4b「生活里找角」练习页（MA-61）。
// 每个生活物体上的角画成两条边，学生点出所有符合要求的角，再按「找好了」。
// 无倒计时、无排名、答错不扣分；界面不显示度数，反馈只说「漏了还是多了」，不说是哪一个。
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show EagerGestureRecognizer;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'learned_knowledge.dart';
import 'math_settlement.dart';
import 'angle_judge.dart' show AngleTarget;
import 'find_angle_judge.dart';
import 'math_verdict.dart';

String findAngleFeedback(FindAngleItem item, Set<String> selected) {
  final r = judgeFindAngle(item, selected);
  if (r.correct) return '找全啦！';
  if (selected.isEmpty) return '先点一点你觉得符合的角吧。';
  if (r.missing > 0 && r.extra > 0) return '有的角点错了，也还有没找到的，再比一比。';
  if (r.extra > 0) return '有的角不太符合，再比一比。';
  return '还有没找到的角，再找找看。';
}

/// 每个选项配一个生活物品小图（Material 图标，随包带字体）；没有登记的物品用三角尺。
/// 不用 emoji：emoji 不在打包字体里，浏览器会去 fonts.gstatic.com 现取彩色表情字体，
/// 网络不通时显示成方框。
const Map<String, IconData> findAngleIcons = {
  '三角尺最大的一角': Icons.square_foot,
  '三角尺最尖的一角': Icons.square_foot,
  '三角尺的一角': Icons.square_foot,
  '三角尺上较小的一角': Icons.square_foot,
  '书本的一角': Icons.menu_book,
  '剪刀张开的口': Icons.content_cut,
  '半开的门缝': Icons.door_front_door,
  '地砖的一角': Icons.grid_view,
  '屋顶的尖角': Icons.home,
  '平放的折叠椅': Icons.event_seat,
  '打开的书页': Icons.auto_stories,
  '打开的折扇': Icons.filter_vintage,
  '打开的笔记本电脑': Icons.laptop_mac,
  '梯子靠墙的角': Icons.stairs,
  '椅子靠背与坐垫': Icons.chair,
  '窗户的一角': Icons.window,
  '红旗的尖角': Icons.flag,
  '红领巾的尖角': Icons.checkroom,
  '课桌的一角': Icons.table_restaurant,
  '铅笔尖': Icons.edit,
  '镜框的一角': Icons.image,
  '黑板的一角': Icons.school,
};

IconData findAngleIcon(String label) =>
    findAngleIcons[label] ?? Icons.square_foot;

class FindAnglePracticeLoader extends StatelessWidget {
  const FindAnglePracticeLoader({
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
              key: Key('find-angle-load-error'),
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
        return FindAnglePracticePage(
          items: parseFindAngleItems(snap.data!),
          groupSize: parseFindAngleGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class FindAnglePracticePage extends StatefulWidget {
  const FindAnglePracticePage({
    super.key,
    required this.items,
    this.groupSize = findAngleDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<FindAngleItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<FindAnglePracticePage> createState() => _FindAnglePracticePageState();
}

class _FindAnglePracticePageState extends State<FindAnglePracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  bool _toolDone = false; // 本题活动角任务已完成
  String? _feedback;
  final Set<String> _selected = {};

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  FindAngleItem get _item => widget.items[_index];

  void _toggle(String id) {
    if (_solved) return;
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
      _checked = false;
      _feedback = null;
    });
  }

  void _check() {
    final item = _item;
    if (!_toolDone) {
      // 先动手：拼出题目要求的角，再点「找好了」。
      setState(() {
        _checked = false;
        _feedback =
            '拖一拖活动角，拼出一个${_goalText(_toolGoals[_index % _toolGoals.length])}的角，点「找好了」。';
      });
      return;
    }
    final r = judgeFindAngle(item, _selected);
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = r.correct;
      _feedback = findAngleFeedback(item, _selected);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _toolDone = false;
      _feedback = null;
      _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return mathSettlement(
        prefix: 'find-angle',
        tracker: _tracker,
        learned: knowledgeItems([
          for (var i = 0; i < _count; i++) widget.items[i].prompt,
        ], findAngleKnowledge),
        // MA-301：结算页「回到课」是回课页（退出本页），不是再开一层「学」页叠在结算上。
        onBack: widget.onBackToLearn == null
            ? null
            : () => Navigator.of(context).maybePop(),
      );
    }
    final item = _item;
    // MA-300：矮屏（手机）上活动角固定在题干下面不随页面滚动，下面的图片区单独滑动，
    // 边看图边量不用来回滚。
    final compact = MediaQuery.sizeOf(context).height < 700;
    final tool = MovableAngleTool(
      key: ValueKey('tool-$_index'),
      goal: _toolGoals[_index % _toolGoals.length],
      onGoalReached: () => _toolDone = true,
      compact: compact,
    );
    return MathPinnedActions(
      key: ValueKey('find-angle-q$_index'), // 换题时滚动回顶部
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 题',
            key: const Key('find-angle-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('find-angle-prompt'),
            style: TextStyle(fontSize: compact ? 17 : 20),
          ),
          if (compact) ...[const SizedBox(height: 4), tool],
        ],
      ),
      content: Column(
        children: [
          Wrap(
            // 手机上内容区只有 280 宽：卡片 128 宽、间距 8，两张并排，滑动时一屏能看到两张。
            spacing: compact ? 8 : 12,
            runSpacing: compact ? 8 : 12,
            children: [for (final c in item.corners) _corner(c, compact)],
          ),
          if (!compact) ...[const SizedBox(height: 12), tool],
          if (_solved) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: Text(
                '收获：找到了 ${[for (final c in item.corners)
                  if (item.answerIds.contains(c.id)) c.label].join('、')}。${item.hint ?? ''}',
                key: const Key('find-angle-gain'),
              ),
            ),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: (_solved || _checked)
                  ? MathVerdict(
                      ok: _solved,
                      child: Text(
                        _feedback!,
                        key: const Key('find-angle-feedback'),
                      ),
                    )
                  : Text(_feedback!, key: const Key('find-angle-feedback')),
            ),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('find-angle-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              MathEnsureVisible(
                child: LxButton.secondary(
                  key: const Key('find-angle-learn'),
                  label: '回去看讲解',
                  onPressed: widget.onBackToLearn,
                ),
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('find-angle-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : LxButton.primary(
              key: const Key('find-angle-check'),
              label: '找好了',
              onPressed: _check,
            ),
    );
  }

  Widget _corner(FindAngleCorner c, [bool compact = false]) {
    final on = _selected.contains(c.id);
    // 检查后，选错的角圈红；已答对时不圈。
    final wrong = _checked && !_solved && on && !_item.answerIds.contains(c.id);
    return InkWell(
      key: Key('find-angle-corner-${c.id}'),
      onTap: _solved ? null : () => _toggle(c.id),
      child: Container(
        width: compact ? 128 : 140,
        decoration: wrong
            ? BoxDecoration(
                border: Border.all(color: const Color(0xFFD32F2F), width: 3),
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Column(
          children: [
            Icon(
              findAngleIcon(c.label),
              key: Key('find-angle-icon-${c.id}'),
              size: 32,
              color: LxColors.brandAccent,
            ),
            if (wrong)
              Text(
                '圈出的这个不太符合',
                key: Key('find-angle-wrong-${c.id}'),
                style: const TextStyle(fontSize: 14),
              ),
            CustomPaint(
              size: const Size(100, 80),
              painter: _AnglePainter(c.degrees, on, showRef: true),
            ),
            Text(c.label, textAlign: TextAlign.center),
            Text(
              on ? '已选' : '点一点',
              key: Key('find-angle-mark-${c.id}'),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// 画一个角：顶点在左下，一条边水平向右，另一条边按度数向上；选中时加粗。
class _AnglePainter extends CustomPainter {
  _AnglePainter(this.degrees, this.selected, {this.showRef = false});
  final double degrees;
  final bool selected;

  /// 画一条浅灰虚线的直角参照边，方便和直角比（不显示度数）。
  final bool showRef;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LxColors.brandAccent
      ..strokeWidth = selected ? 6 : 3
      ..strokeCap = StrokeCap.round;
    final v = Offset(size.width * 0.5, size.height - 8);
    const len = 44.0;
    final rad = degrees * math.pi / 180;
    if (showRef) {
      final ref = Paint()
        ..color = const Color(0xFF9E9E9E)
        ..strokeWidth = 1.5;
      const dash = 4.0;
      for (var d = 0.0; d < len; d += dash * 2) {
        canvas.drawLine(
          v + Offset(0, -d),
          v + Offset(0, -math.min(d + dash, len)),
          ref,
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(v.dx, v.dy - 8, 8, 8),
        ref..style = PaintingStyle.stroke,
      );
    }
    canvas.drawLine(v, v + const Offset(len, 0), paint);
    canvas.drawLine(
      v,
      v + Offset(len * math.cos(rad), -len * math.sin(rad)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_AnglePainter old) =>
      old.degrees != degrees || old.selected != selected;
}

/// 活动角：拖动一条边转一转，和灰色虚线的直角比一比，只说「比直角小 / 是直角 / 比直角大」，不显示度数。
/// 每题的动手任务轮流换：先拼比直角小的，再拼直角，再拼比直角大的。
const List<AngleTarget> _toolGoals = [
  AngleTarget.acute,
  AngleTarget.right,
  AngleTarget.obtuse,
];

String _goalText(AngleTarget g) => switch (g) {
  AngleTarget.acute => '比直角小',
  AngleTarget.right => '正好是直角',
  AngleTarget.obtuse => '比直角大',
};

final ButtonStyle _compactBtn = OutlinedButton.styleFrom(
  minimumSize: const Size(0, 30),
  padding: const EdgeInsets.symmetric(horizontal: 8),
  visualDensity: VisualDensity.compact,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class MovableAngleTool extends StatefulWidget {
  const MovableAngleTool({
    super.key,
    this.goal,
    this.onGoalReached,
    this.compact = false,
  });

  /// 矮屏紧凑版：去掉说明标题、画布和按钮并排，占高约一半。
  final bool compact;

  /// 拼出任务要求的角时回调（只回调一次）。
  final VoidCallback? onGoalReached;

  /// 动手任务：拖出一个符合要求的角；null 表示自由拖。
  final AngleTarget? goal;

  @override
  State<MovableAngleTool> createState() => _MovableAngleToolState();
}

class _MovableAngleToolState extends State<MovableAngleTool> {
  // 起始角不能直接满足任务：要求锐角时从钝角起，其余从锐角起，必须拖过才算。
  late double _deg = widget.goal == AngleTarget.acute ? 120 : 60;
  double get _w => widget.compact ? 140 : 180;
  double get _h => widget.compact ? 92 : 110;
  Offset get _v => Offset(40, _h - 12);

  void _drag(Offset p) {
    final d = p - _v;
    _setDeg(math.atan2(-d.dy, d.dx) * 180 / math.pi);
  }

  /// MA-192：不方便拖（读屏、手指不稳）时，用「小一点／大一点」一次转 15°。
  /// MA-302：拖过之后角度不一定是 15 的倍数（如 144°），点按要先落到最近的 15° 刻度，
  /// 这样无论从哪里起步，点几下都能落在 90° 上。
  void _step(double delta) {
    const grid = 15.0;
    final k = _deg / grid;
    final next = delta > 0
        ? (k.floorToDouble() + 1) * grid
        : (k.ceilToDouble() - 1) * grid;
    _setDeg(next);
  }

  void _setDeg(double v) {
    var a = v;
    if (a < 5) a = 5;
    if (a > 175) a = 175;
    // 靠近直角时吸附，方便拖到正好。
    if ((a - 90).abs() < 3) a = 90;
    setState(() {
      _deg = a;
      _touched = true;
      if (widget.goal != null && _kind == widget.goal && !_reached) {
        _reached = true;
        widget.onGoalReached?.call();
      }
    });
  }

  bool _reached = false;
  bool _touched = false; // 拖过之后才说比直角大还是小

  AngleTarget get _kind => classifyAngle(_deg, 0);

  String get _label => !_touched ? '拖一拖橙色的边试试' : _kindLabel;

  String get _kindLabel =>
      // 写明是「现在」的角：上面的目标行说要拼比直角小，这里说的是手上这个角现在的样子，
      // 不能读成互相矛盾（MA-308）。
      _deg == 90
      ? '现在这个角：正好是直角'
      : (_deg < 90 ? '现在这个角：比直角小（锐角）' : '现在这个角：比直角大（钝角）');

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final pad = RawGestureDetector(
      key: const Key('find-angle-tool-pad'),
      gestures: {
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
      },
      child: Listener(
        onPointerDown: (e) => _drag(e.localPosition),
        onPointerMove: (e) => _drag(e.localPosition),
        child: SizedBox(
          width: _w,
          height: _h,
          child: CustomPaint(painter: _ToolPainter(_deg, _v, _h - 20)),
        ),
      ),
    );
    final goalText = widget.goal == null
        ? null
        : Text(
            _reached
                ? '拼出来了！这个角${_goalText(widget.goal!)}。'
                : '试一试：拖出一个${_goalText(widget.goal!)}的角',
            key: const Key('find-angle-tool-goal'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          );
    final label = Text(_label, key: const Key('find-angle-tool-label'));
    final less = TextButton(
      key: const Key('find-angle-tool-less'),
      onPressed: () => _step(-15),
      child: const Text('角小一点'),
    );
    final more = TextButton(
      key: const Key('find-angle-tool-more'),
      onPressed: () => _step(15),
      child: const Text('角大一点'),
    );
    if (compact) {
      // 手机：任务一行放在上面，下面左边画布、右边读数和两个小按钮上下排，整块约 120 高。
      return Column(
        key: const Key('find-angle-tool'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.goal != null)
            Text(
              _reached
                  ? '拼出来了！这个角${_goalText(widget.goal!)}。'
                  : '试一试：拖出一个${_goalText(widget.goal!)}的角',
              key: const Key('find-angle-tool-goal'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              pad,
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _label,
                      key: const Key('find-angle-tool-label'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    OutlinedButton(
                      key: const Key('find-angle-tool-less'),
                      style: _compactBtn,
                      onPressed: () => _step(-15),
                      child: const Text('角小一点'),
                    ),
                    const SizedBox(height: 4),
                    OutlinedButton(
                      key: const Key('find-angle-tool-more'),
                      style: _compactBtn,
                      onPressed: () => _step(15),
                      child: const Text('角大一点'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      key: const Key('find-angle-tool'),
      children: [
        const Text('活动角：拖一拖橙色的边，和虚线的直角比一比'),
        ?goalText,
        // 放在可滚动页面里：用「立即认领」手势，拖活动角时页面不跟着滚。
        pad,
        label,
        Row(mainAxisSize: MainAxisSize.min, children: [less, more]),
      ],
    );
  }
}

class _ToolPainter extends CustomPainter {
  _ToolPainter(this.deg, this.v, this.len);
  final double deg;
  final Offset v;
  final double len;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = LxColors.brandAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final arm = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final ref = Paint()
      ..color = const Color(0xFF9E9E9E)
      ..strokeWidth = 1.5;
    for (var d = 0.0; d < len; d += 8) {
      canvas.drawLine(v + Offset(0, -d), v + Offset(0, -(d + 4)), ref);
    }
    canvas.drawRect(
      Rect.fromLTWH(v.dx, v.dy - 10, 10, 10),
      ref..style = PaintingStyle.stroke,
    );
    canvas.drawLine(v, v + Offset(len, 0), base);
    final rad = deg * math.pi / 180;
    final tip = v + Offset(len * math.cos(rad), -len * math.sin(rad));
    canvas.drawLine(v, tip, arm);
    canvas.drawCircle(tip, 9, arm..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_ToolPainter old) => old.deg != deg || old.len != len;
}
