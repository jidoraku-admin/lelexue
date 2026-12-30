// 第 1 单元 R6「展开图折叠」练习页（MA-61）。
// 左边是展开图的面片，右边是盒子的六个面：点一片、再点盒面把它放上去；点已放的面可取回。
// 无倒计时、无排名、答错不扣分；反馈只说「这一面还没盖住」，不说该放哪一片。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'learned_knowledge.dart';
import 'math_settlement.dart';
import 'net_judge.dart';
import 'math_verdict.dart';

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

class _NetPageState extends State<NetPracticePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  NetResult? _result;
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
    _result = null;
    _anim.value = 0;
    final item = widget.items[_index];
    if (item.fixedPiece != null) _slots['bottom'] = item.fixedPiece!;
  }

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) _resetBoard();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// 面片已放到盒子的哪一面（没放返回 null）；展开图上据此标「→上面」，方向不用猜。
  String? _faceOf(String pieceId) {
    for (final e in _slots.entries) {
      if (e.value == pieceId) return e.key;
    }
    return null;
  }

  bool _isPlaced(String pieceId) => _slots.containsValue(pieceId);

  void _selectPiece(String id) {
    if (_solved || id == _item.fixedPiece || _isPlaced(id)) return;
    setState(() {
      _selected = _selected == id ? null : id;
      _checked = false;
      _feedback = null;
      _result = null;
      _anim.value = 0;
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
      _result = null;
      _anim.value = 0;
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
    setState(() => _result = r);
    _anim.forward(from: 0);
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
      return mathSettlement(
        prefix: 'net',
        tracker: _tracker,
        learned: knowledgeItems([
          for (var i = 0; i < _count; i++) widget.items[i].prompt,
        ], netKnowledge),
        // MA-301：结算页「回到课」是回课页（退出本页），不是再开一层「学」页叠在结算上。
        onBack: widget.onBackToLearn == null
            ? null
            : () => Navigator.of(context).maybePop(),
      );
    }
    final item = _item;
    final compact = MediaQuery.sizeOf(context).height < 700;
    final promptText = Text(
      item.prompt,
      key: const Key('net-prompt'),
      style: TextStyle(fontSize: compact ? 16 : 20),
    );
    return MathPinnedActions(
      key: ValueKey('net-q$_index'), // 换题时滚动回顶部
      // MA-200：矮屏（360×640）上题干放进可滚动区，固定头只留题号，给展开图和盒面留出高度。
      header: compact
          ? Text('第 ${_index + 1} / $_count 题', key: const Key('net-progress'))
          : Column(
              children: [
                Text(
                  '第 ${_index + 1} / $_count 题',
                  key: const Key('net-progress'),
                ),
                const SizedBox(height: 8),
                promptText,
              ],
            ),
      content: Column(
        children: [
          if (compact) ...[promptText, const SizedBox(height: 8)],
          if (item.foldable)
            Text(
              _selected == null
                  ? '怎么放：先点左边的一片，再点右边亮起来的盒面；点已放好的盒面可取回。'
                  : '已选中一片：现在点右边亮起来的盒面，把它放上去。',
              key: const Key('net-howto'),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _anim,
            builder: (context, _) => _netBoard(item),
          ),
          if (item.foldable) ...[
            SizedBox(height: _compact ? 10 : 16),
            _boxBoard(item),
            SizedBox(height: _compact ? 6 : 12),
            AnimatedBuilder(
              animation: _anim,
              builder: (context, _) => _box3d(),
            ),
          ],
          if (_result != null && !_result!.correct) ..._problemMarks(),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            MathEnsureVisible(
              child: (_solved || _checked)
                  ? MathVerdict(
                      ok: _solved,
                      child: Text(_feedback!, key: const Key('net-feedback')),
                    )
                  : Text(_feedback!, key: const Key('net-feedback')),
            ),
            if (!_solved && _checked && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('net-hint')),
            if (!_solved && _checked && widget.onBackToLearn != null)
              MathEnsureVisible(
                child: LxButton.secondary(
                  key: const Key('net-learn'),
                  label: '回去看讲解',
                  onPressed: widget.onBackToLearn,
                ),
              ),
          ],
        ],
      ),
      actions: _solved
          ? LxButton.primary(
              key: const Key('net-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一题' : '完成',
            )
          : Row(
              children: [
                Expanded(
                  child: LxButton.primary(
                    key: const Key('net-fold'),
                    label: '折起来',
                    onPressed: _fold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LxButton.secondary(
                    key: const Key('net-cannot'),
                    label: '折不成盒',
                    onPressed: _cannotFold,
                  ),
                ),
              ],
            ),
    );
  }

  /// 放错后在图上点明：哪两个面重叠、哪个面缺了。
  List<Widget> _problemMarks() {
    final r = _result!;
    return [
      for (final pair in r.overlapPairs)
        Text(
          '${netFaceLabel[pair.$1]}和${netFaceLabel[pair.$2]}折起来会叠在一起',
          key: Key('net-overlap-${pair.$1}-${pair.$2}'),
          style: const TextStyle(color: Color(0xFFC62828)),
        ),
      for (final f in r.missingFaces)
        Text(
          '${netFaceLabel[f]}缺一片，盒子留了个洞',
          key: Key('net-missing-$f'),
          style: const TextStyle(color: Color(0xFFC62828)),
        ),
    ];
  }

  /// 展开图：按 layout 摆在网格里；已放到盒子上的面片变淡。
  Widget _netBoard(NetItem item) {
    // MA-300：矮屏（360×640）上面片和盒面缩小，展开图与六个盒面一屏看全，不用滚动找片。
    final cell = _compact ? 38.0 : 64.0;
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
              child: _foldWrap(
                item,
                e.key,
                e.value,
                GestureDetector(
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
                          : (_faceOf(e.key) != null
                                ? '${shapeOf[e.key]}\n→${netFaceLabel[_faceOf(e.key)]}'
                                : shapeOf[e.key]!),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: _compact ? 10 : 12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 折叠动画：非底面的面片绕靠近底面片的那条边翻起来；放错的面片标红。
  Widget _foldWrap(NetItem item, String id, NetCell c, Widget child) {
    final wrong = _result?.wrongPieces.contains(id) ?? false;
    Widget out = child;
    if (wrong) {
      out = Stack(
        children: [
          Positioned.fill(child: out),
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                key: Key('net-wrong-$id'),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFC62828), width: 3),
                ),
                alignment: Alignment.topRight,
                child: const Text(
                  '✗',
                  style: TextStyle(color: Color(0xFFC62828), fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final fixed = item.fixedPiece;
    if (_result == null || fixed == null || id == fixed || _anim.value == 0) {
      return out;
    }
    final root = item.layout[fixed]!;
    final dr = root.row - c.row;
    final dc = root.col - c.col;
    final horizontal = dc.abs() >= dr.abs();
    final t = Curves.easeInOut.transform(_anim.value);
    final m = Matrix4.identity()..setEntry(3, 2, 0.002);
    if (horizontal) {
      m.rotateY((dc > 0 ? -1 : 1) * t * math.pi / 3.2);
    } else {
      m.rotateX((dr > 0 ? 1 : -1) * t * math.pi / 3.2);
    }
    final align = horizontal
        ? (dc > 0 ? Alignment.centerRight : Alignment.centerLeft)
        : (dr > 0 ? Alignment.bottomCenter : Alignment.topCenter);
    return Transform(
      key: Key('net-folding-$id'),
      alignment: align,
      transform: m,
      child: out,
    );
  }

  /// 立体盒子：上、前、右三面看得见，放上面片就涂色；折完后盒子「合起来」，
  /// 没盖住的面标红；看不见的三个面用小标签列出同样的状态。
  Widget _box3d() {
    final t = _result == null ? 0.0 : Curves.easeOut.transform(_anim.value);
    final done = _result != null && _result!.correct;
    Color colorOf(String f) {
      final bad =
          _open.contains(f) || (_result?.missingFaces.contains(f) ?? false);
      if (bad) return const Color(0xFFEF9A9A);
      if (_slots[f] != null) return LxColors.brandAccent;
      return const Color(0xFFE0E0E0);
    }

    const hidden = ['bottom', 'back', 'left'];
    return Column(
      key: const Key('net-box3d'),
      children: [
        if (!_compact)
          SizedBox(
            width: 140,
            height: 130,
            child: CustomPaint(
              key: done ? const Key('net-folded-box') : null,
              painter: _BoxPainter(
                top: colorOf('top'),
                front: colorOf('front'),
                right: colorOf('right'),
                open: 1 - t,
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            for (final f in hidden)
              Chip(
                label: Text(
                  '${netFaceLabel[f]}${_slots[f] != null ? "✓" : ""}',
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: colorOf(f),
              ),
          ],
        ),
      ],
    );
  }

  bool get _compact => MediaQuery.sizeOf(context).height < 700;

  /// 盒子的六个面。
  Widget _boxBoard(NetItem item) {
    final shapeOf = {for (final p in item.pieces) p.id: p.shape};
    return Wrap(
      key: const Key('net-box'),
      spacing: 8,
      runSpacing: _compact ? 6 : 8,
      alignment: WrapAlignment.center,
      children: [
        for (final face in netFaceNames)
          GestureDetector(
            key: Key('net-slot-$face'),
            onTap: () => _tapSlot(face),
            child: Container(
              width: 88,
              height: _compact ? 36.0 : 64.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _slots[face] != null
                    ? LxColors.brandAccent
                    : (_selected != null && face != 'bottom'
                          ? const Color(0x33FFC107)
                          : null),
                border: Border.all(
                  color:
                      _open.contains(face) ||
                          (_result?.missingFaces.contains(face) ?? false)
                      ? const Color(0xFFC62828)
                      : LxColors.brandAccent,
                  width:
                      (_open.contains(face) ||
                          (_selected != null &&
                              _slots[face] == null &&
                              face != 'bottom'))
                      ? 3
                      : 1,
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

/// 斜视盒子：open=1 时三个面向外张开（展开状态），open=0 时合成立方体。
class _BoxPainter extends CustomPainter {
  _BoxPainter({
    required this.top,
    required this.front,
    required this.right,
    required this.open,
  });
  final Color top;
  final Color front;
  final Color right;
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    const a = 50.0;
    const dx = a * 0.6;
    const dy = a * 0.35;
    final gap = open * 14;
    final o = Offset(size.width / 2 - dx / 2, size.height / 2 + a / 2);
    Path quad(Offset p, Offset u, Offset v) => Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(p.dx + u.dx, p.dy + u.dy)
      ..lineTo(p.dx + u.dx + v.dx, p.dy + u.dy + v.dy)
      ..lineTo(p.dx + v.dx, p.dy + v.dy)
      ..close();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF5D4037);
    void face(Path path, Color c) {
      canvas.drawPath(path, Paint()..color = c);
      canvas.drawPath(path, edge);
    }

    face(
      quad(o + Offset(-gap, 0), const Offset(a, 0), const Offset(0, -a)),
      front,
    );
    face(
      quad(o + Offset(a + gap, 0), const Offset(dx, -dy), const Offset(0, -a)),
      right,
    );
    face(
      quad(o + Offset(0, -a - gap), const Offset(a, 0), const Offset(dx, -dy)),
      top,
    );
  }

  @override
  bool shouldRepaint(_BoxPainter o) =>
      o.top != top || o.front != front || o.right != right || o.open != open;
}
