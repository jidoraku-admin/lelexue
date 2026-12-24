// MA-104 方块拼放拖放原型：把形状块拖进格子；放不下时标出多出与缺了的格子。
// 无计时、无扣分、不设失败；「重新摆」可清空。原型通过后再做完整关卡。
import 'package:material_ui/material_ui.dart';

import 'tile_judge.dart';

class TilePracticePage extends StatefulWidget {
  const TilePracticePage({super.key, required this.item, this.onDone});
  final TileItem item;
  final VoidCallback? onDone;

  @override
  State<TilePracticePage> createState() => _TilePracticePageState();
}

class _TilePracticePageState extends State<TilePracticePage> {
  static const double cellSize = 40;
  final Map<String, Cell> _placed = {};
  final GlobalKey _boardKey = GlobalKey();
  bool _checked = false;

  (int, int) get _dims {
    var r = 0, c = 0;
    for (final t in widget.item.target) {
      if (t.$1 + 1 > r) r = t.$1 + 1;
      if (t.$2 + 1 > c) c = t.$2 + 1;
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
    final unplaced = [
      for (final p in item.pieces)
        if (!_placed.containsKey(p.id)) p,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(item.prompt, key: const Key('tile-prompt')),
        DragTarget<TilePiece>(
          onAcceptWithDetails: (d) {
            final box =
                _boardKey.currentContext!.findRenderObject() as RenderBox;
            final local = box.globalToLocal(d.offset);
            final anchor = (
              (local.dy / cellSize).round(),
              (local.dx / cellSize).round(),
            );
            setState(() {
              _placed[d.data.id] = anchor;
              _checked = false;
            });
          },
          builder: (context, _, _) => SizedBox(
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
                      child: Container(
                        key: Key('tile-cell-$r-$c'),
                        width: cellSize,
                        height: cellSize,
                        decoration: BoxDecoration(
                          color: _cellColor((r, c), item, covered, result),
                          border: Border.all(color: const Color(0xFFB0BEC5)),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final p in unplaced)
              Draggable<TilePiece>(
                key: Key('tile-piece-${p.id}'),
                data: p,
                feedback: _PieceShape(piece: p, size: cellSize, opacity: .7),
                childWhenDragging: const SizedBox.shrink(),
                child: _PieceShape(piece: p, size: cellSize),
              ),
          ],
        ),
        if (_checked)
          Text(tileFeedback(result), key: const Key('tile-feedback')),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              key: const Key('tile-reset'),
              onPressed: () => setState(() {
                _placed.clear();
                _checked = false;
              }),
              child: const Text('重新摆'),
            ),
            TextButton(
              key: const Key('tile-check'),
              onPressed: () {
                setState(() => _checked = true);
                if (result.correct) widget.onDone?.call();
              },
              child: const Text('摆好了'),
            ),
          ],
        ),
      ],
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
                  color: const Color(0xFF4DB6AC),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
