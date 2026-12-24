// 第 3 单元 B4「条块搭长度」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说长了或短了，不显示正确摆法与换算结果。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'build_button_theme.dart';
import 'length_judge.dart';

// —— 适配共通 DragBuild：数据与判定规则在 length_judge.dart（#2758），此处只做拖拽配置与反馈文案 ——
const String lengthKind = 'bar';
const Map<String, String> lengthBarLabel = {
  'mm': '1 毫米条',
  'cm': '1 厘米条',
  'dm': '1 分米条',
};

String lengthBarOf(String partId) => partId.substring(0, partId.indexOf('-'));

/// 把拖拽放置结果转成条块种类列表（按槽位顺序）。
List<String> lengthPartsOf(Placements p) => [
  for (final id in p.values) lengthBarOf(id),
];

/// 答错提示：只说长了/短了/用错了条，不给数字。
String lengthFeedback(LengthItem item, Placements p) {
  final parts = lengthPartsOf(p);
  if (parts.isEmpty) return '先放几根条块试试吧。';
  if (parts.any((b) => !item.allowedUnits.contains(b))) {
    return '这一题的条块不能这样选哦。';
  }
  final t = judgeLength(item, parts).totalMm;
  return t > item.targetMm ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
}

DragBuildConfig lengthConfigFor(
  LengthItem item, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
}) {
  var seed = 11;
  for (final c in item.id.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    layout: BuildLayout.grid,
    slots: [
      for (var i = 0; i < lengthMaxSlots; i++)
        DragSlot(
          id: 's$i',
          acceptsKind: const {lengthKind},
          row: i ~/ 4, // 每行最多 4 格，窄屏（390）不溢出
          col: i % 4,
        ),
    ],
    parts: [
      for (final bar in item.allowedUnits)
        for (var k = 0; k < lengthMaxSlots; k++)
          DragPart(
            id: '$bar-$k',
            kind: lengthKind,
            label: lengthBarLabel[bar]!,
            reusable: true,
          ),
    ],
    judge: (p) =>
        JudgeResult(correct: judgeLength(item, lengthPartsOf(p)).correct),
    shuffleSeed: seed,
  );
}

class LengthPracticeLoader extends StatelessWidget {
  const LengthPracticeLoader({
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
              key: Key('length-load-error'),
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
        return LengthPracticePage(
          items: parseLengthItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
        );
      },
    );
  }
}

class LengthPracticePage extends StatefulWidget {
  const LengthPracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
  });

  final List<LengthItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<LengthPracticePage> createState() => _LengthPracticePageState();
}

class _LengthPracticePageState extends State<LengthPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  String? _feedback;
  late DragBuildEngine _engine = _newEngine();

  LengthItem get _item => widget.items[_index];

  DragBuildEngine _newEngine() {
    final e = DragBuildEngine();
    e.start(
      lengthConfigFor(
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
          ? '拼对啦！长度正好。'
          : lengthFeedback(item, _engine.placements);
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
          '条块练习完成！本轮答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
          key: const Key('length-summary'),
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
            key: const Key('length-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('length-prompt'),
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
            Text(_feedback!, key: const Key('length-feedback')),
          ],
          if (hint != null) Text('视视提示：$hint', key: const Key('length-hint')),
          if (_engine.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LxButton.primary(
                key: const Key('length-next'),
                onPressed: _next,
                label: _index + 1 < widget.items.length ? '下一题' : '完成',
              ),
            ),
        ],
      ),
    );
  }
}
