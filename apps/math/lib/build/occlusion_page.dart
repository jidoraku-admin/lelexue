// 第 1 单元 B3「找出被挡住的方块」练习页（MA-13，#3）。
// 摆法固定，学生点块位标出「从正面看不到的块」；再点一次取消。
// MA-41：上方画整堆积木的立体图，下方把每排拉开画成立体块供点选（block_scene.dart）。
// 只记第一次检查；答错只标出标错的块并提示漏标数量，不显示正确位置；无倒计时、无扣分。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'block_scene.dart';
import 'build_judge.dart';
import 'occlusion_judge.dart';

class OcclusionPracticeLoader extends StatelessWidget {
  const OcclusionPracticeLoader({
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
              key: Key('occlusion-load-error'),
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
        return OcclusionPracticePage(
          items: parseOcclusionItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
        );
      },
    );
  }
}

class OcclusionPracticePage extends StatefulWidget {
  const OcclusionPracticePage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
  });

  final List<OcclusionItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<OcclusionPracticePage> createState() => _OcclusionPracticePageState();
}

class _OcclusionPracticePageState extends State<OcclusionPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  int _tries = 0;
  bool _done = false;
  Set<String> _marks = {};
  Set<String> _wrong = {};
  String? _feedback;
  // 最少／最多题：学生点格子增减层数（0–3）搭出的摆法。
  List<List<int>> _stack = _emptyStack();

  static List<List<int>> _emptyStack() => [
    for (var r = 0; r < buildSize; r++) List<int>.filled(buildSize, 0),
  ];

  bool get _isStack => _item.goal != OcclusionGoal.match;

  void _bump(int r, int c) {
    if (_done) return;
    setState(() {
      _stack = [
        for (final row in _stack) [...row],
      ];
      _stack[r][c] = (_stack[r][c] + 1) % (buildMaxHeight + 1);
      _feedback = null;
    });
  }

  void _checkStack() {
    final r = judgeStack(_item, _stack);
    if (_tries == 0) {
      _tracker.record(_item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    _tries++;
    setState(() {
      _done = r.correct;
      _feedback = r.correct
          ? '搭对啦！两个方向都符合，块数也正好。'
          : !r.viewsOk
          ? '再试试：有一个方向的视图还不一样。'
          : '再试试：视图对了，块数还可以再想想。';
    });
  }

  Widget _stackBoard() {
    final item = _item;
    final cur = _stack;
    final front = frontViewOf(cur);
    final left = [for (final row in cur) row.reduce((a, b) => a > b ? a : b)];
    final goalWord = item.goal == OcclusionGoal.minBlocks ? '最少' : '最多';
    return Column(
      key: const Key('occlusion-stack'),
      children: [
        Text('点格子加一层（满 3 层再点回空）。目标：$goalWord用几块？'),
        const SizedBox(height: 8),
        for (var r = 0; r < buildSize; r++)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 40, child: Text(_rowNames[r])),
              for (var c = 0; c < buildSize; c++)
                Padding(
                  padding: const EdgeInsets.all(2),
                  child: LxButton.secondary(
                    key: Key('occlusion-cell-$r-$c'),
                    onPressed: () => _bump(r, c),
                    label: '${cur[r][c]}',
                    expand: false,
                  ),
                ),
              SizedBox(
                width: 72,
                child: Text(
                  '${left[r]}/${item.leftView![r]}'
                  '${left[r] == item.leftView![r] ? ' ✓' : ''}',
                  key: Key('occlusion-left-$r'),
                ),
              ),
            ],
          ),
        const Text('↑ 右侧：左面看（现在/要求）'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 40),
            for (var c = 0; c < buildSize; c++)
              SizedBox(
                width: 72,
                child: Text(
                  '${front[c]}/${item.frontView![c]}'
                  '${front[c] == item.frontView![c] ? ' ✓' : ''}',
                  key: Key('occlusion-front-$c'),
                ),
              ),
          ],
        ),
        const Text('↑ 正面看（现在/要求）'),
        Text('现在用了 ${totalOf(cur)} 块', key: const Key('occlusion-total')),
      ],
    );
  }

  OcclusionItem get _item => widget.items[_index];

  void _toggle(String id) {
    if (_done) return;
    setState(() {
      _marks = {..._marks};
      if (!_marks.add(id)) _marks.remove(id);
      _wrong = {};
    });
  }

  void _check() {
    if (_isStack) return _checkStack();
    final r = judgeOcclusion(_item, _marks);
    if (_tries == 0) {
      _tracker.record(_item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    _tries++;
    setState(() {
      _wrong = r.wrongMarks;
      _done = r.correct;
      _feedback = r.correct
          ? '找对啦！这些块被前面的块挡住了。'
          : r.wrongMarks.isNotEmpty
          ? '有 ${r.wrongMarks.length} 个标错了，红框的再想想。'
          : '还有 ${r.missed} 个被挡住的块没找到。';
    });
  }

  void _next() {
    setState(() {
      _index++;
      _tries = 0;
      _done = false;
      _marks = {};
      _wrong = {};
      _stack = _emptyStack();
      _feedback = null;
    });
  }

  static const List<String> _rowNames = ['后排', '中排', '前排'];

  String _id(BlockPos b) => occlusionCellId(b.row, b.col, b.level);

  /// 把一排拉开画成立体积木，点块做标记。
  Widget _row(int r) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(width: 40, child: Text(_rowNames[r])),
          BlockScene(
            key: Key('occlusion-row-$r'),
            heights: _item.heights,
            row: r,
            side: 34,
            colorOf: (b) => _marks.contains(_id(b))
                ? BlockColors.marked
                : BlockColors.normal,
            labelOf: (b) => _marks.contains(_id(b)) ? '挡' : null,
            badBlocks: {
              for (final b in BlockScene(heights: _item.heights).paintOrder)
                if (_wrong.contains(_id(b))) b,
            },
            onTapBlock: (b) => _toggle(_id(b)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return const Center(
        child: Text('找方块练习完成！', key: Key('occlusion-summary')),
      );
    }
    final item = _item;
    final hint = _tries >= 3 && !_done ? item.hint : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('occlusion-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('occlusion-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          if (_isStack)
            _stackBoard()
          else ...[
            BlockScene(
              key: const Key('occlusion-scene'),
              heights: item.heights,
              side: 44,
            ),
            const Text('▲ 正面（视视站在这里看）'),
            const SizedBox(height: 12),
            const Text('把积木一排一排拉开：点一下块做标记，再点取消。'),
            for (var r = 0; r < buildSize; r++) _row(r),
          ],
          const SizedBox(height: 12),
          if (!_done)
            LxButton.primary(
              key: const Key('occlusion-check'),
              onPressed: _check,
              label: '检查',
            ),
          if (_feedback != null)
            Text(_feedback!, key: const Key('occlusion-feedback')),
          if (hint != null)
            Text('视视提示：$hint', key: const Key('occlusion-hint')),
          if (_done)
            LxButton.primary(
              key: const Key('occlusion-next'),
              onPressed: _next,
              label: _index + 1 < widget.items.length ? '下一题' : '完成',
            ),
        ],
      ),
    );
  }
}
