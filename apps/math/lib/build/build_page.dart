// 第 1 单元「方块搭建」练习页（MA-13，#3）。
// 一题一个引擎；放置、撤回、判定由共通 DragBuildView 完成。数学只负责题干、
// 向导文案、掌握度记录（只记第一次提交，重试不刷次数，规则同选择题）。
// 无倒计时、无扣分；答错只标位置，不显示正确摆法。
// MA-41：下方随时画出学生已搭积木的立体图（block_scene.dart）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'block_scene.dart';
import 'build_judge.dart';

/// 读取资源后进入搭建练习；加载失败只提示，不影响选择题关卡。
class BuildPracticeLoader extends StatelessWidget {
  const BuildPracticeLoader({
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
              key: Key('build-load-error'),
              child: Text('搭建题暂时打不开，先去做选择题吧。'),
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
        return BuildPracticePage(
          items: parseBuildItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
        );
      },
    );
  }
}

/// 搭建结束时给一句「你刚才用到的道理」（MA-46-e，B1）：对应本轮题型，不排名。
String buildRuleSentence(List<BuildItem> items) {
  final hasFill = items.any((e) => e.variant == 'B2');
  final hasView = items.any((e) => e.variant != 'B2');
  if (hasFill && hasView) {
    return '先看上面和正面两个视图各说了什么，再数一数已有的块，补够就对了。';
  }
  if (hasFill) return '先数已经有几块，再用总数减去它，就知道还要补几块。';
  return '从上面看告诉你哪一格有块，从正面看告诉你每列有几块，两个合起来就能搭对。';
}

class BuildPracticePage extends StatefulWidget {
  const BuildPracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
    this.closingText,
  });

  /// 全部做完后在小结下多显示的一句话（单元挑战用，MA-46-e）。
  final String? closingText;
  final List<BuildItem> items;
  final MasteryTracker? tracker;

  /// 有知识点新达到 1★ 时回调，草稿交数据平台发布。
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<BuildPracticePage> createState() => _BuildPracticePageState();
}

class _BuildPracticePageState extends State<BuildPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  String? _feedback;
  late DragBuildEngine _engine = _newEngine();

  BuildItem get _item => widget.items[_index];

  DragBuildEngine _newEngine() {
    final e = DragBuildEngine();
    e.start(
      buildConfigFor(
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
      _feedback = r.completed ? '搭对啦！从这里看，和图一模一样。' : '从这里看，还差一点，再调一调。';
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '搭建练习完成！本轮答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
              key: const Key('build-summary'),
            ),
            const SizedBox(height: 12),
            if (widget.closingText != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.closingText!,
                  key: const Key('build-closing'),
                ),
              )
            else
              Text(
                '你刚才用到的道理：${buildRuleSentence(widget.items)}',
                key: const Key('build-rule'),
              ),
          ],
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
            key: const Key('build-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('build-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 4),
          const Text('上面一行在后面，下面一行离你最近。'),
          const SizedBox(height: 12),
          // 共通 DragBuildView 没有变化通知；松手后下一拍刷新立体图即可。
          Listener(
            onPointerUp: (_) => Future.microtask(() {
              if (mounted) setState(() {});
            }),
            child: DragBuildView(
              key: ValueKey(item.id),
              engine: _engine,
              submitLabel: '检查',
            ),
          ),
          const SizedBox(height: 12),
          const Text('你搭的积木（立体图）：'),
          const SizedBox(height: 4),
          BlockScene(
            key: const Key('build-scene'),
            heights: heightsOf(_engine.placements),
          ),
          const Text('▲ 正面'),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('build-feedback')),
          ],
          if (hint != null) Text('视视提示：$hint', key: const Key('build-hint')),
          if (_engine.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LxButton.primary(
                key: const Key('build-next'),
                onPressed: _next,
                label: _index + 1 < widget.items.length ? '下一题' : '完成',
              ),
            ),
        ],
      ),
    );
  }
}
