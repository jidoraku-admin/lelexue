// 第 1 单元 R6「展开图折叠」练习页（MA-61）。
// 左边是展开图的面片，右边是盒子的六个面：点一片、再点盒面把它放上去；点已放的面可取回。
// 无倒计时、无排名、答错不扣分；反馈只说「这一面还没盖住」，不说该放哪一片。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'net_judge.dart';

String netFeedback(NetItem item, {required bool correct, List<String>? open}) {
  if (correct) return item.foldable ? '折成盒啦！' : '没错，这张折不成盒。';
  if (!item.foldable) return '再想想，折起来有没有两个面叠到一起？';
  final names = (open ?? const <String>[])
      .map((f) => netFaceLabel[f])
      .join('、');
  return names.isEmpty ? '再折一折看看。' : '这一面还没盖住：$names';
}

class NetPracticeLoader extends StatelessWidget {
  const NetPracticeLoader({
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
            const Center(
              key: Key('net-load-error'),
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
        return NetPracticePage(
          items: parseNetItems(snap.data!),
          groupSize: parseNetGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

class NetPracticePage extends StatefulWidget {
  const NetPracticePage({
    super.key,
    required this.items,
    this.groupSize = netDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<NetItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<NetPracticePage> createState() => _NetPageState();
}

class _NetPageState extends State<NetPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  bool _solved = false;
  bool _checked = false;
  String? _feedback;
  List<String> _open = const [];

  /// 盒面 → 放在上面的面片 id。
  final Map<String, String> _slots = {};
  String? _selected;

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  NetItem get _item => widget.items[_index];

  void _resetBoard() {
    _slots.clear();
    _selected = null;
    _open = const [];
    final item = widget.items[_index];
    if (item.fixedPiece != null) _slots['bottom'] = item.fixedPiece!;
  }

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) _resetBoard();
  }

  bool _isPlaced(String pieceId) => _slots.containsValue(pieceId);

  void _selectPiece(String id) {
    if (_solved || id == _item.fixedPiece || _isPlaced(id)) return;
    setState(() {
      _selected = _selected == id ? null : id;
      _checked = false;
      _feedback = null;
    });
  }

  void _tapSlot(String face) {
    if (_solved || !_item.foldable) return;
    if (face == 'bottom') return; // 底面片已固定
    setState(() {
      final current = _slots[face];
      if (_selected != null) {
        _slots[face] = _selected!;
        _selected = null;
      } else if (current != null) {
        _slots.remove(face); // 取回
      }
      _checked = false;
      _feedback = null;
    });
  }

  void _finish(bool correct, List<String> open) {
    final item = _item;
    if (!_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, correct);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
    setState(() {
      _checked = true;
      _solved = correct;
      _open = open;
      _feedback = netFeedback(item, correct: correct, open: open);
    });
  }

  void _fold() {
    final item = _item;
    if (!item.foldable) {
      _finish(false, const []);
      return;
    }
    final placement = {for (final e in _slots.entries) e.value: e.key};
    final r = judgeNet(item, placement);
    _finish(r.correct, r.uncoveredFaces);
  }

  void _cannotFold() => _finish(judgeCannotFold(_item), const []);

  void _next() {
    setState(() {
      _index++;
      _recorded = false;
      _solved = false;
      _checked = false;
      _feedback = null;
      if (_index < widget.items.length) _resetBoard();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) {
      return Center(
        child: LxCard(
          key: const Key('net-rest'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '这一组做完啦！答对 ${_tracker.totalCorrect} / ${_tracker.totalAttempts} 题',
                key: const Key('net-summary'),
              ),
              const SizedBox(height: 8),
              const Text('视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。'),
            ],
          ),
        ),
      );
    }
    final item = _item;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text('第 ${_index + 1} / $_count 题', key: const Key('net-progress')),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('net-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          _netBoard(item),
          if (item.foldable) ...[const SizedBox(height: 16), _boxBoard(item)],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('net-feedback')),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('net-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              LxButton.secondary(
                key: const Key('net-learn'),
                label: '回去看讲解',
                onPressed: widget.onBackToLearn,
              ),
          ],
          const SizedBox(height: 12),
          if (_solved)
            LxButton.primary(
              key: const Key('net-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                LxButton.primary(
                  key: const Key('net-fold'),
                  label: '折起来',
                  expand: false,
                  onPressed: _fold,
                ),
                LxButton.secondary(
                  key: const Key('net-cannot'),
                  label: '折不成盒',
                  expand: false,
                  onPressed: _cannotFold,
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// 展开图：按 layout 摆在网格里；已放到盒子上的面片变淡。
  Widget _netBoard(NetItem item) {
    const cell = 64.0;
    var maxRow = 0;
    var maxCol = 0;
    for (final c in item.layout.values) {
      if (c.row > maxRow) maxRow = c.row;
      if (c.col > maxCol) maxCol = c.col;
    }
    final shapeOf = {for (final p in item.pieces) p.id: p.shape};
    return SizedBox(
      key: const Key('net-board'),
      width: (maxCol + 1) * cell,
      height: (maxRow + 1) * cell,
      child: Stack(
        children: [
          for (final e in item.layout.entries)
            Positioned(
              left: e.value.col * cell,
              top: e.value.row * cell,
              width: cell,
              height: cell,
              child: GestureDetector(
                key: Key('net-piece-${e.key}'),
                onTap: () => _selectPiece(e.key),
                child: Container(
                  margin: const EdgeInsets.all(1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _selected == e.key
                        ? LxColors.brandAccent
                        : (_isPlaced(e.key) ? null : LxColors.brandAccent),
                    border: Border.all(
                      color: LxColors.brandAccent,
                      width: _selected == e.key ? 3 : 1,
                    ),
                  ),
                  child: Text(
                    e.key == item.fixedPiece
                        ? '底\n${shapeOf[e.key]}'
                        : shapeOf[e.key]!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 盒子的六个面。
  Widget _boxBoard(NetItem item) {
    final shapeOf = {for (final p in item.pieces) p.id: p.shape};
    return Wrap(
      key: const Key('net-box'),
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final face in netFaceNames)
          GestureDetector(
            key: Key('net-slot-$face'),
            onTap: () => _tapSlot(face),
            child: Container(
              width: 88,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _slots[face] != null ? LxColors.brandAccent : null,
                border: Border.all(
                  color: LxColors.brandAccent,
                  width: _open.contains(face) ? 3 : 1,
                ),
              ),
              child: Text(
                _slots[face] == null
                    ? netFaceLabel[face]!
                    : '${netFaceLabel[face]}\n${shapeOf[_slots[face]]}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}
