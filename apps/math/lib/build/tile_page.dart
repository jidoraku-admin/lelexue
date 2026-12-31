// MA-104 方块拼放拖放原型：把形状块拖进格子；放不下时标出多出与缺了的格子。
// 无计时、无扣分、不设失败；「重新摆」可清空，点已放的块可拿回，点选块再点格子也能放。原型通过后再做完整关卡。
import 'package:material_ui/material_ui.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'learned_knowledge.dart';
import 'math_settlement.dart';
import 'math_verdict.dart';
import 'tile_judge.dart';

class TilePracticePage extends StatefulWidget {
  const TilePracticePage({
    super.key,
    required this.item,
    this.onDone,
    this.onMiss,
    this.onBackToLearn,
  });
  final TileItem item;

  /// 答错时「回去看讲解」的入口（MA-303）。
  final VoidCallback? onBackToLearn;
  final VoidCallback? onDone;

  /// 点「摆好了」但没拼满：只用于记录，不扣分。
  final VoidCallback? onMiss;

  @override
  State<TilePracticePage> createState() => _TilePracticePageState();
}

const _wrongStyle = TextStyle(
  color: Color(0xFFC62828),
  fontWeight: FontWeight.w700,
);
class _TilePracticePageState extends State<TilePracticePage> {
  /// 格子边长：不再把整个页面等比缩小（原先手机上格子只剩 16px），而是按屏幕定大小——
  /// 手机（矮屏）34（行数多的大题 32，不低于 32），宽屏按剩余高度放大到最多 48，其余 40。
  /// 放不下的大题由上面的滚动区承接。
  double get cellSize {
    final m = MediaQuery.sizeOf(context);
    final rows = _dims.$1;
    var maxH = 0;
    for (final p in widget.item.pieces) {
      for (final c in p.cells) {
        if (c.$1 + 1 > maxH) maxH = c.$1 + 1;
      }
    }
    if (m.width >= 900 && m.height >= 760) {
      // 510 ≈ 题干、进度、数格选项（含加减一行）、提示和按钮占的高度。
      return ((m.height - 510) / (rows + maxH)).floorToDouble().clamp(32, 48);
    }
    if (m.height < 700) return rows + maxH > 8 ? 32 : 34;
    return 40;
  }

  final Map<String, Cell> _placed = {};
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  final GlobalKey _boardKey = GlobalKey();
  bool _checked = false;

  /// MA-108：确认前先数出已摆的格数（只用课本内的数量关系：一块几格、合起来几格）。
  int? _count;
  bool _countWrong = false;

  /// 点选备用：先点手上的块，再点格子，块的左上角放到那一格（拖不动时也能玩）。
  String? _selected;

  /// 点选放不下时的提示（不扣分、不收回别的块）。
  String? _placeHint;

  /// 点已放下的块：整块回到手上，不算失败。
  String? _pieceAt(Cell cell) {
    for (final p in widget.item.pieces) {
      final a = _placed[p.id];
      if (a != null && p.at(a).contains(cell)) return p.id;
    }
    return null;
  }

  /// MA-141：手上有块时，只检查这块放不放得下；放不下就提示，不收回已放的别的块。
  void _tapCell(Cell cell) {
    final sel = _selected;
    if (sel != null) {
      final piece = widget.item.pieces.firstWhere((p) => p.id == sel);
      final (rows, cols) = _dims;
      final occupied = <Cell>{
        for (final p in widget.item.pieces)
          if (p.id != sel && _placed[p.id] != null) ...p.at(_placed[p.id]!),
      };
      final bad = piece
          .at(cell)
          .any(
            (c) =>
                occupied.contains(c) ||
                c.$1 < 0 ||
                c.$2 < 0 ||
                c.$1 >= rows ||
                c.$2 >= cols,
          );
      setState(() {
        _checked = false;
        _count = null;
        _countWrong = false;
        if (bad) {
          _placeHint = '这里放不下：已有方块或超出格子了，换个位置试试。';
        } else {
          _placeHint = null;
          _placed[sel] = cell;
          _selected = null;
        }
      });
      return;
    }
    final hit = _pieceAt(cell);
    if (hit == null) return;
    setState(() {
      _checked = false;
      _count = null;
      _countWrong = false;
      _placeHint = null;
      _placed.remove(hit);
    });
  }

  (int, int) get _dims {
    var r = 0, c = 0;
    for (final t in widget.item.target) {
      if (t.$1 + 1 > r) r = t.$1 + 1;
      if (t.$2 + 1 > c) c = t.$2 + 1;
    }
    // 「一条平均分成 N 格」的分数题：板子就是 1×N 的整条，不多画行列。
    final whole = RegExp(r'平均分成\s*(\d+)\s*格').firstMatch(widget.item.prompt);
    if (whole != null && r == 1) {
      final n = int.parse(whole.group(1)!);
      if (n >= c) return (1, n);
    }
    // 「平均分成 4 格（2×2）」：整块方板就是 2×2，不多画一圈空格（MA-308）。
    final grid = RegExp(r'（(\d+)×(\d+)）').firstMatch(widget.item.prompt);
    if (grid != null) {
      final a = int.parse(grid.group(1)!);
      final b = int.parse(grid.group(2)!);
      if (a >= r && b >= c) return (a, b);
    }
    return (r + 1, c + 1);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final (rows, cols) = _dims;
    final result = judgeTiles(item, _placed);
    final covered = <Cell>{
      for (final p in item.pieces)
        if (_placed[p.id] != null) ...p.at(_placed[p.id]!),
    };
    final totalCells = [for (final p in item.pieces) p.cells.length]
        .fold(0, (a, b) => a + b);
    final unplaced = [
      for (final p in item.pieces)
        if (!_placed.containsKey(p.id)) p,
    ];
    var maxH = 0;
    for (final p in item.pieces) {
      for (final c in p.cells) {
        if (c.$1 + 1 > maxH) maxH = c.$1 + 1;
      }
    }
    final trayHeight = maxH * cellSize;
    // MA-300：题面固定在上，棋盘/拼块/数格选项在中间滚动（格子保持原大小，不再被缩到 16px），
    // 提示和「重新摆/摆好了」固定在底部。
    // 矮屏上题干跟着内容一起放进滚动区，给棋盘和拼块多腾 50 来像素，两者能同屏看全。
    final compact = MediaQuery.sizeOf(context).height < 700;
    final promptText = Text(
      item.prompt,
      key: const Key('tile-prompt'),
      textAlign: TextAlign.center,
    );
    return MathPinnedActions(
      horizontal: 16,
      controller: compact ? _scroll : null,
      topPadding: compact ? 2 : null,
      bottomPadding: compact ? 8 : 24,
      header: compact ? null : promptText,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (compact) ...[promptText, const SizedBox(height: 8)],
          Align(
            alignment: Alignment.topCenter,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DragTarget<TilePiece>(
                    onAcceptWithDetails: (d) {
                      final box =
                          _boardKey.currentContext!.findRenderObject()
                              as RenderBox;
                      final local = box.globalToLocal(d.offset);
                      final anchor = (
                        (local.dy / cellSize).round(),
                        (local.dx / cellSize).round(),
                      );
                      setState(() {
                        _placed[d.data.id] = anchor;
                        _placeHint = null;
                        _selected = null;
                        _checked = false;
                        _count = null;
                        _countWrong = false;
                      });
                    },
                    // MA-108：棋盘过宽时整体缩小，保证所有列都在屏幕内。
                    builder: (context, _, _) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        key: _boardKey,
                        width: cols * cellSize,
                        height: rows * cellSize,
                        child: Stack(
                          key: const Key('tile-board'),
                          children: [
                            for (var r = 0; r < rows; r++)
                              for (var c = 0; c < cols; c++)
                                Positioned(
                                  left: c * cellSize,
                                  top: r * cellSize,
                                  child: Semantics(
                                    label:
                                        '第${r + 1}行第${c + 1}列，'
                                        '${covered.contains((r, c)) ? '已摆方块' : '空格'}',
                                    button: true,
                                    excludeSemantics: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _tapCell((r, c)),
                                      child: Container(
                                        key: Key('tile-cell-$r-$c'),
                                        width: cellSize,
                                        height: cellSize,
                                        decoration: BoxDecoration(
                                          color: _cellColor(
                                            (r, c),
                                            item,
                                            covered,
                                            result,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFB0BEC5),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // MA-302：棋盘和待摆拼块之间留出间隔和一条细线，剩下的块不再像棋盘多出的一格。
                  const SizedBox(height: 8),
                  const Divider(height: 1, thickness: 1),
                  const SizedBox(height: 8),
                  // MA-109：拼块排成一行，太宽时整体缩小，不再上下堆成 L 形。
                  // MA-138：块全放下后这一行也占着原高度，下面的按钮不位移。
                  SizedBox(
                    height: trayHeight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final p in unplaced)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Draggable<TilePiece>(
                                key: Key('tile-piece-${p.id}'),
                                data: p,
                                feedback: _PieceShape(
                                  piece: p,
                                  size: cellSize,
                                  opacity: .7,
                                ),
                                childWhenDragging: const SizedBox.shrink(),
                                child: Semantics(
                                  label:
                                      '拼块，共${p.cells.length}格'
                                      '${_selected == p.id ? '，已选中' : ''}',
                                  button: true,
                                  excludeSemantics: true,
                                  child: GestureDetector(
                                    key: Key('tile-pick-${p.id}'),
                                    onTap: () => setState(() {
                                      _selected = _selected == p.id
                                          ? null
                                          : p.id;
                                      _placeHint = null;
                                    }),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        border: _selected == p.id
                                            ? Border.all(
                                                color: const Color(0xFFFFB300),
                                                width: 3,
                                              )
                                            : null,
                                      ),
                                      child: _PieceShape(
                                        piece: p,
                                        size: cellSize,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 矮屏上块都摆好后自动滚到数格选项，学生不用自己去找（MA-300）。
          MathEnsureVisible(
            key: ValueKey('tile-count-${compact && unplaced.isEmpty}'),
            enabled: compact && unplaced.isEmpty,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                const Text('先数一数：摆上去的方块一共几格？', key: Key('tile-count-ask')),
                if (totalCells > 12)
                  // MA-192：格数多时不排一长串数字（会占掉好几行、压缩棋盘），改成一行加减。
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const Key('tile-count-minus'),
                        tooltip: '少一格',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: (_count ?? 0) > 0
                            ? () => setState(() {
                                _count = (_count ?? 0) - 1;
                                _countWrong = false;
                              })
                            : null,
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          _count == null ? '?' : '$_count',
                          key: const Key('tile-count-value'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('tile-count-plus'),
                        tooltip: '多一格',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: (_count ?? 0) < totalCells
                            ? () => setState(() {
                                _count = (_count ?? 0) + 1;
                                _countWrong = false;
                              })
                            : null,
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: 4,
                    runSpacing: 0,
                    children: [
                      for (var n = 0; n <= totalCells; n++)
                        ChoiceChip(
                          showCheckmark: false,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          key: Key('tile-count-$n'),
                          label: Text('$n'),
                          selected: _count == n,
                          onSelected: (_) => setState(() {
                            _count = n;
                            _countWrong = false;
                          }),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          if (_countWrong || (_checked && !result.correct))
            MathWrongHelp(
              hint: '先数一数目标有几格，再选形状正好拼满的块，不能重叠也不能留空。',
              hintKey: const Key('tile-hint'),
              onBackToLearn: widget.onBackToLearn,
              backKey: const Key('tile-learn'),
            ),
        ],
      ),
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // MA-138：提示位固定高度，出现提示时下面的按钮不位移。
          SizedBox(
            height: compact ? 36 : 48,
            child: Center(
              child: _placeHint != null
                  ? Text(
                      _placeHint!,
                      key: const Key('tile-place-hint'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : _countWrong
                  ? const Text(
                      '✗ 再数一数，一格一格点着数。',
                      key: Key('tile-count-wrong'),
                      style: _wrongStyle,
                    )
                  : _checked
                  ? Text(
                      result.correct
                          ? tileFeedback(result)
                          : '✗ ${tileFeedback(result)}',
                      key: const Key('tile-feedback'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: result.correct ? null : _wrongStyle,
                    )
                  : null,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                key: const Key('tile-reset'),
                onPressed: () => setState(() {
                  _placed.clear();
                  _placeHint = null;
                  _checked = false;
                  _count = null;
                  _countWrong = false;
                }),
                child: const Text('重新摆'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                key: const Key('tile-check'),
                onPressed: () {
                  if (_count != covered.length) {
                    // 数错也算这关没有一次答对（只记录，不扣分）。
                    widget.onMiss?.call();
                    setState(() => _countWrong = true);
                    return;
                  }
                  setState(() => _checked = true);
                  if (result.correct) {
                    widget.onDone?.call();
                  } else {
                    widget.onMiss?.call();
                  }
                },
                child: const Text('摆好了'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _cellColor(
    Cell cell,
    TileItem item,
    Set<Cell> covered,
    TileResult result,
  ) {
    if (_checked && result.extra.contains(cell)) return const Color(0xFFFFCDD2);
    if (covered.contains(cell)) return const Color(0xFF81C784);
    if (_checked && result.missing.contains(cell)) {
      return const Color(0xFFFFF59D);
    }
    return item.target.contains(cell)
        ? const Color(0xFFE3F2FD)
        : const Color(0xFFFFFFFF);
  }
}

class _PieceShape extends StatelessWidget {
  const _PieceShape({
    required this.piece,
    required this.size,
    this.opacity = 1,
  });
  final TilePiece piece;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    var h = 0, w = 0;
    for (final c in piece.cells) {
      if (c.$1 + 1 > h) h = c.$1 + 1;
      if (c.$2 + 1 > w) w = c.$2 + 1;
    }
    return SizedBox(
      width: w * size,
      height: h * size,
      child: Stack(
        children: [
          for (final c in piece.cells)
            Positioned(
              left: c.$2 * size,
              top: c.$1 * size,
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4DB6AC),
                    border: Border.all(color: const Color(0xFF00695C)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 读取题目文件后进入一组方块拼放关卡。
class TilePracticeLoader extends StatelessWidget {
  const TilePracticeLoader({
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
              key: Key('tile-load-error'),
              child: Text('这组题暂时打不开，先去做别的题吧。'),
            ),
          );
        }
        if (!snap.hasData) {
          return mathLoadFrame(
            context,
            const Center(child: CircularProgressIndicator()),
          );
        }
        // MA-108：外层练习外壳已有标题栏，这里不再套第二层。
        return TileSeriesPage(
          items: parseTileItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}

/// 一组关卡依次拼；每关第一次「摆好了」就拼满记对，否则记错。无计时、不设失败。
class TileSeriesPage extends StatefulWidget {
  const TileSeriesPage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<TileItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<TileSeriesPage> createState() => _TileSeriesPageState();
}

class _TileSeriesPageState extends State<TileSeriesPage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _missed = false;
  bool _solved = false;
  int _roundCorrect = 0;
  int _roundTotal = 0;

  void _record() {
    _roundTotal++;
    if (!_missed) _roundCorrect++;
    _tracker.record(widget.items[_index].knowledgePointId, !_missed);
    final drafts = _tracker.takeNewDrafts();
    if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return mathSettlement(
        prefix: 'tile',
        tracker: _tracker,
        learned: knowledgeItems([
          for (final it in widget.items) it.prompt,
        ], tileKnowledge),
        firstTryCorrect: _roundCorrect,
        total: _roundTotal,
        // 换不了题的玩法不放「再玩一组」，与其他玩法统一（MA-185 ⑦）。
      );
    }
    final item = widget.items[_index];
    // MA-300：矮屏上各处留白收紧，棋盘和拼块才能同屏放下（格子 34px）。
    final compact = MediaQuery.sizeOf(context).height < 700;
    // MA-109：「下一关」固定在底部（占位不变），出现时页面不位移。
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(top: compact ? 4 : 12),
          child: Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('tile-progress'),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: compact ? 0 : 8,
            ),
            child: TilePracticePage(
              key: ValueKey(item.id),
              item: item,
              onBackToLearn: widget.onBackToLearn,
              onMiss: () => _missed = true,
              onDone: () {
                if (_solved) return;
                _solved = true;
                _record();
                setState(() {});
              },
            ),
          ),
        ),
        SizedBox(
          height: compact ? 56 : 64,
          child: _solved
              ? Center(
                  child: ElevatedButton(
                    key: const Key('tile-next'),
                    onPressed: () => setState(() {
                      _index++;
                      _missed = false;
                      _solved = false;
                    }),
                    child: Text(
                      _index + 1 >= widget.items.length ? '完成' : '下一题',
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }
}
