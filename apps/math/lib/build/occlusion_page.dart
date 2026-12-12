// 第 1 单元 B3「找出被挡住的方块」练习页（MA-13，#3）。
// 摆法固定，学生点块位标出「从正面看不到的块」；再点一次取消。
// 只记第一次检查；答错只标出标错的块并提示漏标数量，不显示正确位置；无倒计时、无扣分。
import 'package:material_ui/material_ui.dart';

import '../mastery/mastery_tracker.dart';
import 'build_judge.dart';
import 'occlusion_judge.dart';

const String occlusionItemsAssetPath =
    'assets/data/math-g3-unit01-occlusion-items.json';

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
          return const Center(
            key: Key('occlusion-load-error'),
            child: Text('这组题暂时打不开，先去做别的题吧。'),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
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
      _feedback = null;
    });
  }

  Widget _block(int r, int c, int level) {
    final id = occlusionCellId(r, c, level);
    final marked = _marks.contains(id);
    final bad = _wrong.contains(id);
    return GestureDetector(
      key: Key('block-$id'),
      onTap: () => _toggle(id),
      child: Container(
        width: 56,
        height: 36,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: marked ? const Color(0xFFFFE08A) : const Color(0xFFBFD9F5),
          border: Border.all(
            color: bad ? const Color(0xFFD32F2F) : const Color(0xFF4A78A8),
            width: bad ? 3 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(marked ? '挡' : ''),
      ),
    );
  }

  Widget _cell(int r, int c) {
    final h = _item.heights[r][c];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var level = h; level >= 1; level--) _block(r, c, level),
        if (h == 0) const SizedBox(width: 60, height: 40),
      ],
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
          const SizedBox(height: 4),
          const Text('上面一行在后面，下面一行离你最近。点一下块做标记，再点取消。'),
          const SizedBox(height: 12),
          for (var r = 0; r < buildSize; r++)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [for (var c = 0; c < buildSize; c++) _cell(r, c)],
            ),
          const SizedBox(height: 12),
          if (!_done)
            FilledButton(
              key: const Key('occlusion-check'),
              onPressed: _check,
              child: const Text('检查'),
            ),
          if (_feedback != null)
            Text(_feedback!, key: const Key('occlusion-feedback')),
          if (hint != null)
            Text('视视提示：$hint', key: const Key('occlusion-hint')),
          if (_done)
            FilledButton(
              key: const Key('occlusion-next'),
              onPressed: _next,
              child: Text(_index + 1 < widget.items.length ? '下一题' : '完成'),
            ),
        ],
      ),
    );
  }
}
