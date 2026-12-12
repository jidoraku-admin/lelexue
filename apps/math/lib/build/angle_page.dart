// 第 5 单元 B6「角卡拼搭」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说角小了或大了，不显示正确摆法与度数。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../mastery/mastery_tracker.dart';
import 'angle_judge.dart';

const String angleItemsAssetPath =
    'assets/data/math-g3-unit05-build-items.json';

// —— 适配共通 DragBuild：数据与判定规则在 angle_judge.dart，此处只做拖拽配置与反馈文案 ——
const String angleKind = 'card';
const Map<String, String> angleCardLabel = {'half': '半直角卡', 'right': '直角卡'};

String angleCardOf(String partId) => partId.substring(0, partId.indexOf('-'));

/// 把拖拽放置结果转成卡片种类列表（按槽位顺序）。
List<String> angleCardsOf(Placements p) => [
  for (final id in p.values) angleCardOf(id),
];

/// 答错提示：只说角小了/大了/用错了卡，不给度数。
String angleFeedback(AngleItem item, Placements p) {
  final cards = angleCardsOf(p);
  if (cards.isEmpty) return '先放几张角卡试试吧。';
  if (cards.any((c) => !item.allowedCards.contains(c))) {
    return '这一题的角卡不能这样选哦。';
  }
  final u = judgeAngle(item, cards).units;
  if (u >= angleStraightUnits) return '这个角张得太大了，已经不是我们认识的角啦。';
  final now = angleKindOf(u);
  final want = item.target;
  if (now == null) return '再调一调角卡吧。';
  return now.index > want.index ? '拼出的角有点大了，再调一调。' : '拼出的角有点小了，再调一调。';
}

DragBuildConfig angleConfigFor(
  AngleItem item, {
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
      for (var i = 0; i < angleMaxSlots; i++)
        DragSlot(id: 's$i', acceptsKind: const {angleKind}, row: 0, col: i),
    ],
    parts: [
      for (final card in item.allowedCards)
        for (var k = 0; k < angleMaxSlots; k++)
          DragPart(
            id: '$card-$k',
            kind: angleKind,
            label: angleCardLabel[card]!,
            reusable: true,
          ),
    ],
    judge: (p) =>
        JudgeResult(correct: judgeAngle(item, angleCardsOf(p)).correct),
    shuffleSeed: seed,
  );
}

class AnglePracticeLoader extends StatelessWidget {
  const AnglePracticeLoader({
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
          return const Center(
            key: Key('angle-load-error'),
            child: Text('这组题暂时打不开，先去做别的题吧。'),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return AnglePracticePage(
          items: parseAngleItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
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
  });

  final List<AngleItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<AnglePracticePage> createState() => _AnglePracticePageState();
}

class _AnglePracticePageState extends State<AnglePracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  String? _feedback;
  late DragBuildEngine _engine = _newEngine();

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
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _feedback = r.completed
          ? '拼对啦！这个角正好符合要求。'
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

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return Center(
        child: Text(
          '角卡练习完成！本轮答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
          key: const Key('angle-summary'),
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
            key: const Key('angle-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('angle-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 12),
          DragBuildView(
            key: ValueKey(item.id),
            engine: _engine,
            submitLabel: '检查',
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('angle-feedback')),
          ],
          if (hint != null) Text('视视提示：$hint', key: const Key('angle-hint')),
          if (_engine.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledButton(
                key: const Key('angle-next'),
                onPressed: _next,
                child: Text(_index + 1 < widget.items.length ? '下一题' : '完成'),
              ),
            ),
        ],
      ),
    );
  }
}
