// 第 1 单元「观察物体」立体积木图（MA-41，#3；S-45-z 真人测试反馈：学立体要画立体图）。
// 用斜二测画法（课本「观察物体」常用）：正面是正方形，顶面、右侧面是往右上退后的平行四边形。
// 3×3 底面，行 0 在后、行 2 在前（离观察者最近），每格 0–3 块，与 build_judge.dart 的模型一致。
// 两种排法：
// - 合在一起（[BlockScene.rows] 为空）：整堆积木的立体图，后排往右上退；
// - 只画一排（[BlockScene.rows] 给一行）：用于「把每排拉开」后逐块点选，所有块的正面都露出来。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

import 'build_judge.dart';

/// 一块积木的位置：行（0 在后）、列（0 在左）、层（1 在最下）。
@immutable
class BlockPos {
  const BlockPos(this.row, this.col, this.level);
  final int row;
  final int col;
  final int level;

  @override
  bool operator ==(Object other) =>
      other is BlockPos &&
      other.row == row &&
      other.col == col &&
      other.level == level;

  @override
  int get hashCode => Object.hash(row, col, level);
}

/// 立体图的几何：块边长 [side]，退后方向每排的偏移 [depth]（斜二测取边长一半、约 40°）。
class BlockGeometry {
  BlockGeometry({required this.side, required this.rowsShown, this.colGap = 0})
    : depth = Offset(side * 0.38, -side * 0.32);

  final double side;
  final Offset depth;

  /// 画在一起的排数（合在一起 3 排；拉开时 1 排）。
  final int rowsShown;

  /// 列与列之间的空隙（拉开时留出右侧面）。
  final double colGap;

  static const double pad = 4;

  Size get size => Size(
    pad * 2 +
        buildSize * side +
        (buildSize - 1) * colGap +
        rowsShown * depth.dx,
    pad * 2 + buildMaxHeight * side + rowsShown * -depth.dy,
  );

  /// 第 [depthIndex] 排（0 = 最前）、第 [col] 列、第 [level] 层积木正面左下角。
  Offset frontBottomLeft(int depthIndex, int col, int level) => Offset(
    pad + col * (side + colGap) + depthIndex * depth.dx,
    size.height - pad - (level - 1) * side + depthIndex * depth.dy,
  );

  /// 一块积木的外轮廓（正面 + 顶面 + 右侧面合起来的六边形）。
  Path outline(Offset p) {
    final s = side, d = depth;
    return Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(p.dx + s, p.dy)
      ..lineTo(p.dx + s + d.dx, p.dy + d.dy)
      ..lineTo(p.dx + s + d.dx, p.dy - s + d.dy)
      ..lineTo(p.dx + d.dx, p.dy - s + d.dy)
      ..lineTo(p.dx, p.dy - s)
      ..close();
  }
}

/// 积木颜色：正面原色，顶面更亮，右侧面更暗，看起来有立体感。
class BlockColors {
  const BlockColors(this.front, this.top, this.side);
  final Color front;
  final Color top;
  final Color side;

  static const normal = BlockColors(
    Color(0xFF7FB3E6),
    Color(0xFFC4DFF7),
    Color(0xFF4F86BF),
  );
  static const marked = BlockColors(
    Color(0xFFFFD15C),
    Color(0xFFFFE9A8),
    Color(0xFFDDA82A),
  );
}

/// 立体积木图。给 [onTapBlock] 时可点选积木（点到最前面的那块）。
class BlockScene extends StatelessWidget {
  const BlockScene({
    super.key,
    required this.heights,
    this.side = 40,
    this.row,
    this.colorOf,
    this.badBlocks = const {},
    this.labelOf,
    this.onTapBlock,
  });

  /// 摆法：3 行 × 3 列，每格 0–3（行 0 在后）。
  final List<List<int>> heights;
  final double side;

  /// 只画这一排（拉开看）；为空时画整堆。
  final int? row;
  final BlockColors Function(BlockPos)? colorOf;

  /// 红框标出的块（答错时）。
  final Set<BlockPos> badBlocks;

  /// 块正面上的字（如「挡」）。
  final String? Function(BlockPos)? labelOf;
  final ValueChanged<BlockPos>? onTapBlock;

  BlockGeometry get _geo => BlockGeometry(
    side: side,
    rowsShown: row == null ? buildSize - 1 : 0,
    colGap: row == null ? 0 : side * 0.5,
  );

  /// 由后往前、由下往上、由左往右的画法顺序；后画的会盖住先画的。
  List<BlockPos> get paintOrder => [
    for (var r = 0; r < buildSize; r++)
      if (row == null || row == r)
        for (var l = 1; l <= buildMaxHeight; l++)
          for (var c = 0; c < buildSize; c++)
            if (heights[r][c] >= l) BlockPos(r, c, l),
  ];

  int _depthIndex(int r) => row == null ? buildSize - 1 - r : 0;

  Offset _anchor(BlockGeometry g, BlockPos b) =>
      g.frontBottomLeft(_depthIndex(b.row), b.col, b.level);

  /// 积木正面中心（相对本图左上角），供测试与提示定位。
  Offset frontCenterOf(BlockPos b) {
    final g = _geo;
    return _anchor(g, b) + Offset(side / 2, -side / 2);
  }

  /// 点到的积木：倒着找，最前面盖住的优先。
  BlockPos? hitTestBlock(Offset local) {
    final g = _geo;
    for (final b in paintOrder.reversed) {
      if (g.outline(_anchor(g, b)).contains(local)) return b;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final g = _geo;
    final paint = CustomPaint(
      size: g.size,
      painter: _BlockPainter(
        geometry: g,
        order: paintOrder,
        anchor: (b) => _anchor(g, b),
        floorRows: [
          for (var r = 0; r < buildSize; r++)
            if (row == null || row == r) _depthIndex(r),
        ],
        colorOf: colorOf ?? (_) => BlockColors.normal,
        bad: badBlocks,
        labelOf: labelOf,
      ),
    );
    if (onTapBlock == null) return paint;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final b = hitTestBlock(d.localPosition);
        if (b != null) onTapBlock!(b);
      },
      child: paint,
    );
  }
}

class _BlockPainter extends CustomPainter {
  _BlockPainter({
    required this.geometry,
    required this.order,
    required this.anchor,
    required this.floorRows,
    required this.colorOf,
    required this.bad,
    required this.labelOf,
  });

  final BlockGeometry geometry;
  final List<BlockPos> order;
  final Offset Function(BlockPos) anchor;
  final List<int> floorRows;
  final BlockColors Function(BlockPos) colorOf;
  final Set<BlockPos> bad;
  final String? Function(BlockPos)? labelOf;

  static final Paint _edge = Paint()
    ..color = const Color(0xFF2F4F6F)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final s = g.side, d = g.depth;
    // 底面格子：每排一条，让孩子看出「前、中、后」三排。
    final floorFill = Paint()..color = const Color(0xFFEDE7DA);
    final floorEdge = Paint()
      ..color = const Color(0xFFB9AE96)
      ..style = PaintingStyle.stroke;
    for (final di in floorRows.toList()..sort((a, b) => b.compareTo(a))) {
      for (var c = 0; c < buildSize; c++) {
        final p = g.frontBottomLeft(di, c, 1);
        final cell = Path()
          ..moveTo(p.dx, p.dy)
          ..lineTo(p.dx + s, p.dy)
          ..lineTo(p.dx + s + d.dx, p.dy + d.dy)
          ..lineTo(p.dx + d.dx, p.dy + d.dy)
          ..close();
        canvas.drawPath(cell, floorFill);
        canvas.drawPath(cell, floorEdge);
      }
    }
    for (final b in order) {
      final p = anchor(b);
      final col = colorOf(b);
      final front = Rect.fromLTWH(p.dx, p.dy - s, s, s);
      final top = Path()
        ..moveTo(p.dx, p.dy - s)
        ..lineTo(p.dx + s, p.dy - s)
        ..lineTo(p.dx + s + d.dx, p.dy - s + d.dy)
        ..lineTo(p.dx + d.dx, p.dy - s + d.dy)
        ..close();
      final right = Path()
        ..moveTo(p.dx + s, p.dy)
        ..lineTo(p.dx + s + d.dx, p.dy + d.dy)
        ..lineTo(p.dx + s + d.dx, p.dy - s + d.dy)
        ..lineTo(p.dx + s, p.dy - s)
        ..close();
      canvas.drawPath(top, Paint()..color = col.top);
      canvas.drawPath(top, _edge);
      canvas.drawPath(right, Paint()..color = col.side);
      canvas.drawPath(right, _edge);
      canvas.drawRect(front, Paint()..color = col.front);
      canvas.drawRect(front, _edge);
      final label = labelOf?.call(b);
      if (label != null && label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: s * 0.42,
              color: const Color(0xFF3A2A00),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, front.center - Offset(tp.width / 2, tp.height / 2));
      }
      if (bad.contains(b)) {
        canvas.drawPath(
          geometry.outline(p),
          Paint()
            ..color = LxColors.error
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BlockPainter old) => true;
}
