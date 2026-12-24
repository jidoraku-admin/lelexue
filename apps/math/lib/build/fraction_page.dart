// 第 6 单元 B5「分块拼分数」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说多了或少了，不显示正确份数。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'build_button_theme.dart';
import 'fraction_judge.dart';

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
  });

  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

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
  });

  final List<FractionItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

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
      return Center(
        child: Text(
          '份块练习完成！本轮答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
          key: const Key('fraction-summary'),
        ),
      );
    }
    final item = _item;
    final hint = _engine.hintsAvailable ? item.hint : null;
    return SingleChildScrollView(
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
          BuildButtonTheme(
            child: DragBuildView(
              key: ValueKey(item.id),
              engine: _engine,
              submitLabel: '检查',
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('fraction-feedback')),
          ],
          if (hint != null) Text('视视提示：$hint', key: const Key('fraction-hint')),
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
