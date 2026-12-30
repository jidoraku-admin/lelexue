// 第 5 单元 B6「角卡拼搭」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说多了或少了，不显示正确份数。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'angle_judge.dart';
import 'build_button_theme.dart';
import 'math_settlement.dart';
import 'math_verdict.dart';

/// 摆出的卡拼成的角：直角卡 90°、半直角卡 45°，依次接在同一个顶点上（只画图，不写度数）。
class AnglePreview extends StatelessWidget {
  const AnglePreview({
    super.key,
    required this.rightCards,
    required this.halfCards,
  });
  final int rightCards;
  final int halfCards;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    height: 130,
    child: CustomPaint(
      key: const Key('angle-preview'),
      painter: AnglePreviewPainter(rightCards, halfCards),
    ),
  );
}

class AnglePreviewPainter extends CustomPainter {
  AnglePreviewPainter(this.rightCards, this.halfCards);
  final int rightCards;
  final int halfCards;

  /// 每张卡的扇形角度（弧度），先直角卡后半直角卡。
  List<double> get sweeps => [
    for (var i = 0; i < rightCards; i++) math.pi / 2,
    for (var i = 0; i < halfCards; i++) math.pi / 4,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final o = Offset(24, size.height - 14);
    const r = 100.0;
    var start = 0.0; // 从水平向右的边起，逆时针往上转
    const colors = [Color(0xFF64B5F6), Color(0xFFFFB74D), Color(0xFF81C784)];
    var i = 0;
    for (final sw in sweeps) {
      final paint = Paint()
        ..color = colors[i++ % colors.length].withValues(alpha: 0.75);
      canvas.drawArc(
        Rect.fromCircle(center: o, radius: r),
        -start - sw,
        sw,
        true,
        paint,
      );
      start += sw;
    }
    final line = Paint()
      ..color = const Color(0xFF37474F)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(o, o + const Offset(r, 0), line);
    if (start > 0) {
      canvas.drawLine(
        o,
        o + Offset(math.cos(start) * r, -math.sin(start) * r),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(AnglePreviewPainter old) =>
      old.rightCards != rightCards || old.halfCards != halfCards;
}

const String angleRightKind = 'right-card';
const String angleHalfKind = 'half-card';

/// 统计摆出的直角卡、半直角卡张数。
({int right, int half}) angleCountsOf(Placements p) => (
  right: p.values.where((v) => v.startsWith('r-')).length,
  half: p.values.where((v) => v.startsWith('h-')).length,
);

/// 答错提示：只说比目标大了或小了，不给度数。
String angleFeedback(AngleItem item, Placements p) {
  if (p.isEmpty) return '先放几张卡试试吧。';
  final c = angleCountsOf(p);
  final r = judgeAngle(item, c.right, c.half);
  if (r.kind == null) return '拼得太大了，拿掉一张试试。';
  final units = c.right * 2 + c.half;
  final targetUnits = switch (item.target) {
    AngleTarget.acute => 1,
    AngleTarget.right => 2,
    AngleTarget.obtuse => 3,
  };
  return units < targetUnits ? '拼得有点小了，再调一调。' : '拼得有点大了，再调一调。';
}

DragBuildConfig angleConfigFor(
  AngleItem item, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
}) {
  var seed = 17;
  for (final c in item.id.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  const slotCount = angleMaxCards * 2;
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    // 自由布局：共通网格槽固定 64 宽，「半直角卡」会折成「半直角/卡」；这里槽宽 96。
    // 每行最多 3 格（3×96+间距 ≈ 312），窄屏（390）不溢出。
    layout: BuildLayout.free,
    slots: [
      for (var i = 0; i < slotCount; i++)
        DragSlot(
          id: 's$i',
          acceptsKind: const {angleRightKind, angleHalfKind},
          x: (i % 3) * 104.0,
          y: (i ~/ 3) * 64.0,
          w: 96,
          h: 56,
        ),
    ],
    parts: [
      for (var k = 0; k < angleMaxCards; k++)
        DragPart(id: 'r-$k', kind: angleRightKind, label: '直角卡'),
      for (var k = 0; k < angleMaxCards; k++)
        DragPart(id: 'h-$k', kind: angleHalfKind, label: '半直角卡'),
    ],
    judge: (p) {
      final c = angleCountsOf(p);
      return JudgeResult(correct: judgeAngle(item, c.right, c.half).correct);
    },
    shuffleSeed: seed,
  );
}

class AnglePracticeLoader extends StatelessWidget {
  const AnglePracticeLoader({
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
            Center(
              key: Key('angle-load-error'),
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
        return AnglePracticePage(
          items: parseAngleItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class AnglePracticePage extends StatefulWidget {
  const AnglePracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<AngleItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（MA-303）。
  final VoidCallback? onBackToLearn;

  @override
  State<AnglePracticePage> createState() => _AnglePracticePageState();
}

class _AnglePracticePageState extends State<AnglePracticePage> {
  late MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  // 再玩一组：只为本局星级计分，不再重复记入掌握度。
  bool _replay = false;
  bool _recorded = false;
  String? _feedback;
  late DragBuildEngine _engine = _newEngine();
  // MA-192：上方的角预览要跟着摆放走。引擎没有变化通知，而读屏/无障碍点按不产生指针抬手事件，
  // 所以每帧结束后核对一次摆放张数，变了就刷新（不依赖指针事件）。
  ({int right, int half}) _shown = (right: 0, half: 0);
  bool _watching = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPersistentFrameCallback((_) {
      if (!_watching || !mounted) return;
      if (angleCountsOf(_engine.placements) != _shown) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      }
    });
  }

  @override
  void dispose() {
    _watching = false;
    super.dispose();
  }

  AngleItem get _item => widget.items[_index];

  DragBuildEngine _newEngine() {
    final e = DragBuildEngine();
    e.start(
      angleConfigFor(
        widget.items[_index],
        onAnswer: (_) {},
        onResult: _onResult,
      ),
    );
    return e;
  }

  void _onResult(BuildResult r) {
    final item = _item;
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, r.completed);
      final drafts = _tracker.takeNewDrafts();
      if (!_replay && drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _feedback = r.completed
          ? '拼对啦！这个角正好。'
          : angleFeedback(item, _engine.placements);
    });
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _feedback = null;
      if (_index < widget.items.length) _engine = _newEngine();
    });
  }

  void _again() {
    setState(() {
      _replay = true;
      _tracker = MasteryTracker();
      _index = 0;
      _recorded = false;
      _feedback = null;
      _engine = _newEngine();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return mathSettlement(
        prefix: 'angle',
        tracker: _tracker,
        onReplay: _again,
        learned: mathLearnedItems([
          for (final it in widget.items) (title: it.prompt, hint: it.hint),
        ]),
      );
    }
    final item = _item;
    final hint = _engine.hintsAvailable ? item.hint : null;
    // 题号与题干固定在上，反馈和「下一题」固定在下：手机矮屏上答对后不用滚动就能点到下一题。
    return MathPinnedActions(
      key: ValueKey('angle-q$_index'), // 换题时滚动回顶部
      header: Column(
        children: [
          Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('angle-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('angle-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
        ],
      ),
      content: Column(
        children: [
          Builder(
            builder: (_) {
              final c = angleCountsOf(_engine.placements);
              _shown = c;
              return AnglePreview(rightCards: c.right, halfCards: c.half);
            },
          ),
          const SizedBox(height: 8),
          BuildButtonTheme(
            child: DragBuildView(
              key: ValueKey(item.id),
              engine: _engine,
              submitLabel: '检查',
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: MathVerdict(
                ok: _engine.completed,
                child: Text(_feedback!, key: const Key('angle-feedback')),
              ),
            ),
          ],
          if (_feedback != null && !_engine.completed)
            MathWrongHelp(
              hint: item.hint,
              hintKey: const Key('angle-hint'),
              onBackToLearn: widget.onBackToLearn,
              backKey: const Key('angle-learn'),
            )
          else if (hint != null)
            Text('视视提示：$hint', key: const Key('angle-hint')),
        ],
      ),
      actions: _engine.completed
          ? LxButton.primary(
              key: const Key('angle-next'),
              onPressed: _next,
              label: _index + 1 < widget.items.length ? '下一题' : '完成',
            )
          : const SizedBox.shrink(),
    );
  }
}
