// 第 1 单元 B3「找出被挡住的方块」练习页（MA-13，#3）。
// 摆法固定，学生点选从正面看不到的块；检查后只提示标错的位置与漏标数量，
// 不显示正确答案。无倒计时、无扣分；掌握度只记第一次检查。
import 'package:material_ui/material_ui.dart';

import '../mastery/mastery_tracker.dart';
import 'build_judge.dart';
import 'occlusion_judge.dart';

const String occlusionItemsAssetPath =
    'assets/data/math-g3-unit01-occlusion-items.json';

/// 读取资源后进入 B3 练习；加载失败只提示。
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
            key: Key('occ-load-error'),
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
  int _checks = 0;
  bool _recorded = false;
  bool _done = false;
  String? _feedback;
  Set<String> _wrong = {};
  final Set<String> _marks = {};

  OcclusionItem get _item => widget.items[_index];

  void _toggle(String id) {
    if (_done) return;
    setState(() {
      if (!_marks.remove(id)) _marks.add(id);
      _wrong = {};
      _feedback = null;
    });
  }

  void _check() {
    final r = judgeOcclusion(_item, _marks);
    _checks++;
    if (!_recorded) {
      _recorded = true;
      _tracker.record(_item.knowledgePointId, r.correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _wrong = r.wrongMarks;
      _done = r.correct;
      if (r.correct) {
        _feedback = '找对啦！这些块都被前面的挡住了。';
      } else if (r.wrongMarks.isNotEmpty) {
        _feedback = '红色的块从正面其实看得到（或那里没有块），再想想。';
      } else {
        _feedback = '还有 ${r.missed} 块没找到，再看看。';
      }
    });
  }

  void _next() {
    setState(() {
      _index++;
      _checks = 0;
      _recorded = false;
      _done = false;
      _feedback = null;
      _wrong = {};
      _marks.clear();
    });
  }

  Widget _block(int r, int c, int level) {
    final id = occlusionCellId(r, c, level);
    final marked = _marks.contains(id);
    final bad = _wrong.contains(id);
    return Padding(
      padding: const EdgeInsets.all(1),
      child: InkWell(
        key: ValueKey('occ-$id'),
        onTap: () => _toggle(id),
        child: Container(
          width: 32,
          height: 24,
          alignment: Alignment.center,
          color: bad
              ? Colors.red.shade200
              : marked
              ? Colors.orange.shade300
              : Colors.blue.shade100,
          child: Text(marked ? '✕' : ''),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return Center(
        child: Text(
          '练习完成！本轮答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
          key: const Key('occ-summary'),
        ),
      );
    }
    final item = _item;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('occ-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('occ-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 4),
          const Text('上面一行在后面，下面一行离你最近。点一下标记，再点取消。'),
          const SizedBox(height: 12),
          for (var r = 0; r < buildSize; r++)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var c = 0; c < buildSize; c++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      height: 3 * 26.0,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          for (var l = item.heights[r][c]; l >= 1; l--)
                            _block(r, c, l),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          if (!_done)
            FilledButton(
              key: const Key('occ-check'),
              onPressed: _marks.isEmpty ? null : _check,
              child: const Text('检查'),
            ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('occ-feedback')),
          ],
          if (_checks >= 3 && !_done && item.hint != null)
            Text('视视提示：${item.hint}', key: const Key('occ-hint')),
          if (_done)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledButton(
                key: const Key('occ-next'),
                onPressed: _next,
                child: Text(_index + 1 < widget.items.length ? '下一题' : '完成'),
              ),
            ),
        ],
      ),
    );
  }
}
