// 第 3 单元 B4「条块搭长度」练习页（MA-13，#3）。
// 放置、撤回、判定由共通 DragBuildView 完成；数学只负责题干、反馈文案与掌握度（只记第一次提交）。
// 无倒计时、无扣分；答错只说长了或短了，不显示正确摆法与换算结果。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../mastery/mastery_tracker.dart';
import 'length_judge.dart';

const String lengthItemsAssetPath =
    'assets/data/math-g3-unit03-build-items.json';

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
          return const Center(
            key: Key('length-load-error'),
            child: Text('这组题暂时打不开，先去做别的题吧。'),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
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
          DragBuildView(
            key: ValueKey(item.id),
            engine: _engine,
            submitLabel: '检查',
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('length-feedback')),
          ],
          if (hint != null) Text('视视提示：$hint', key: const Key('length-hint')),
          if (_engine.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledButton(
                key: const Key('length-next'),
                onPressed: _next,
                child: Text(_index + 1 < widget.items.length ? '下一题' : '完成'),
              ),
            ),
        ],
      ),
    );
  }
}
