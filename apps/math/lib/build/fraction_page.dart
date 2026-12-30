// 第 6 单元 B5「分块拼分数」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说多了或少了，不显示正确份数。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'build_button_theme.dart';
import 'math_settlement.dart';
import 'math_verdict.dart';
import 'fraction_judge.dart';

/// 把一个整体平均分成 [parts] 份的圆饼，已摆出的 [filled] 份涂色（格数与题目分母一致，不写分数）。
class FractionPie extends StatelessWidget {
  const FractionPie({
    super.key,
    required this.parts,
    required this.filled,
    this.bar = false,
  });
  final int parts;
  final int filled;

  /// 题干写「长条/长方形」时画成长条，不再画圆。
  final bool bar;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: bar ? 240 : 140,
    height: bar ? 70 : 140,
    child: CustomPaint(
      key: const Key('fraction-pie'),
      painter: FractionPiePainter(parts, filled, bar: bar),
    ),
  );
}

class FractionPiePainter extends CustomPainter {
  FractionPiePainter(this.parts, this.filled, {this.bar = false});
  final int parts;
  final int filled;
  final bool bar;

  @override
  void paint(Canvas canvas, Size size) {
    if (bar) {
      final box = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
      final w = box.width / parts;
      final fillP = Paint()..color = const Color(0xFFFFB74D);
      final lineP = Paint()
        ..color = const Color(0xFF37474F)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      for (var i = 0; i < parts; i++) {
        final r = Rect.fromLTWH(box.left + i * w, box.top, w, box.height);
        if (i < filled) canvas.drawRect(r, fillP);
        canvas.drawRect(r, lineP);
      }
      return;
    }
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    final rect = Rect.fromCircle(center: c, radius: r);
    final sweep = 2 * math.pi / parts;
    final fill = Paint()..color = const Color(0xFFFFB74D);
    final line = Paint()
      ..color = const Color(0xFF37474F)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < parts; i++) {
      final a = -math.pi / 2 + i * sweep;
      if (i < filled) canvas.drawArc(rect, a, sweep, true, fill);
      canvas.drawArc(rect, a, sweep, true, line);
    }
  }

  @override
  bool shouldRepaint(FractionPiePainter old) =>
      old.parts != parts || old.filled != filled || old.bar != bar;
}

// —— 适配共通 DragBuild：数据与判定规则在 fraction_judge.dart，此处只做拖拽配置与反馈文案 ——
const String fractionKind = 'slice';

/// 答错提示：只说多了/少了，不给份数。
String fractionFeedback(FractionItem item, Placements p) {
  final n = p.length;
  if (n == 0) return '先放几块试试吧。';
  final tooFew = item.mode == FractionMode.exact
      ? n < item.count
      : n <= item.count;
  return tooFew ? '摆得有点少了，再调一调。' : '摆得有点多了，再调一调。';
}

DragBuildConfig fractionConfigFor(
  FractionItem item, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
}) {
  var seed = 13;
  for (final c in item.id.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    layout: BuildLayout.grid,
    slots: [
      for (var i = 0; i < item.parts; i++)
        DragSlot(id: 's$i', acceptsKind: const {fractionKind}, row: 0, col: i),
    ],
    parts: [
      for (var k = 0; k < item.parts; k++)
        DragPart(id: 'f-$k', kind: fractionKind, label: '1/${item.parts} 块'),
    ],
    judge: (p) => JudgeResult(correct: judgeFraction(item, p.length).correct),
    shuffleSeed: seed,
  );
}

class FractionPracticeLoader extends StatelessWidget {
  const FractionPracticeLoader({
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
              key: Key('fraction-load-error'),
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
        return FractionPracticePage(
          items: parseFractionItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class FractionPracticePage extends StatefulWidget {
  const FractionPracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });

  final List<FractionItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 答错时「回去看讲解」的入口（MA-303）。
  final VoidCallback? onBackToLearn;

  @override
  State<FractionPracticePage> createState() => _FractionPracticePageState();
}

class _FractionPracticePageState extends State<FractionPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  String? _feedback;
  late DragBuildEngine _engine = _newEngine();

  FractionItem get _item => widget.items[_index];

  DragBuildEngine _newEngine() {
    final e = DragBuildEngine();
    e.start(
      fractionConfigFor(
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
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _feedback = r.completed
          ? '摆对啦！份数正好。'
          : fractionFeedback(item, _engine.placements);
    });
  }

  /// 答错讲解：多了/少了的一句话 + 本题说明（没有说明就说一遍规则）。
  String _wrongExplain(FractionItem item) {
    // 提示已在下面单独显示时不重复。
    if (_engine.hintsAvailable && item.hint != null) return _feedback!;
    final tip = item.hint ?? '想一想：整体平均分成 ${item.parts} 份，每份是 1/${item.parts}。';
    return '$_feedback\n$tip';
  }

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _feedback = null;
      if (_index < widget.items.length) _engine = _newEngine();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return mathSettlement(
        prefix: 'fraction',
        tracker: _tracker,
        learned: mathLearnedItems([
          for (final it in widget.items) (title: it.prompt, hint: it.hint),
        ]),
      );
    }
    final item = _item;
    final hint = _engine.hintsAvailable ? item.hint : null;
    return SingleChildScrollView(
      key: ValueKey('fraction-scroll-$_index'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('fraction-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('fraction-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 12),
          FractionPie(
            parts: item.parts,
            filled: _engine.placements.length,
            bar: item.prompt.contains('长条') || item.prompt.contains('长方形'),
          ),
          const SizedBox(height: 8),
          Listener(
            // 放块、撤回、清空都以抬手结束，抬手后刷新上方圆饼。
            onPointerUp: (_) =>
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() {});
                }),
            child: BuildButtonTheme(
              child: DragBuildView(
                key: ValueKey(item.id),
                engine: _engine,
                submitLabel: '检查',
              ),
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            // 答对一句话；答错带 ✗ 标题和讲解，和选择题练习的反馈面板一致（MA-300）。
            MathEnsureVisible(
              key: ValueKey('fraction-fb-$_index-${_engine.completed}'),
              child: _engine.completed
                  ? FeedbackSheet.correct(
                      key: const Key('fraction-feedback'),
                      message: _feedback!,
                    )
                  : FeedbackSheet.explain(
                      key: const Key('fraction-feedback'),
                      title: '✗ 还差一点',
                      message: _wrongExplain(item),
                      onContinue: () => setState(() => _feedback = null),
                    ),
            ),
          ],
          if (_feedback != null && !_engine.completed)
            MathWrongHelp(
              hint: hint,
              hintKey: const Key('fraction-hint'),
              onBackToLearn: widget.onBackToLearn,
              backKey: const Key('fraction-learn'),
            )
          else if (hint != null)
            Text('视视提示：$hint', key: const Key('fraction-hint')),
          if (_engine.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LxButton.primary(
                key: const Key('fraction-next'),
                onPressed: _next,
                label: _index + 1 < widget.items.length ? '下一题' : '完成',
              ),
            ),
        ],
      ),
    );
  }
}
