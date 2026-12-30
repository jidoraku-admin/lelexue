// u01.l2 第 7 屏：检查装置气密性（课本 P25 附近「检查装置的气密性」，以摘要与本课讲解为准）。
// 把导管一端放入水中，用手紧握试管外壁：管内空气受热膨胀，导管口有气泡冒出；
// 松手后管内气体冷却收缩，水被压入导管，形成一段水柱，说明装置不漏气。
import 'package:material_ui/material_ui.dart';

import '../atom_draw.dart';
import '../figure_kit.dart';

enum TightnessStage { start, grasp, release }

String tightnessCaption(TightnessStage s) => switch (s) {
  TightnessStage.start => '导管一端放入水中，先不动',
  TightnessStage.grasp => '手紧握试管外壁：导管口有气泡冒出',
  TightnessStage.release => '松开手：导管内形成一段水柱，装置不漏气',
};

class TightnessFigure extends StatefulWidget {
  const TightnessFigure({super.key});

  @override
  State<TightnessFigure> createState() => _TightnessFigureState();
}

class _TightnessFigureState extends State<TightnessFigure> {
  TightnessStage stage = TightnessStage.start;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-tightness'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：${tightnessCaption(stage)}',
          child: CustomPaint(
            painter: TightnessPainter(stage),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (s, t) in [
              (TightnessStage.start, '放入水中'),
              (TightnessStage.grasp, '手握试管'),
              (TightnessStage.release, '松开手'),
            ])
              ChoiceChip(
                label: Text(t),
                selected: stage == s,
                onSelected: (_) => setState(() => stage = s),
              ),
          ],
        ),
      ],
    );
  }
}

class TightnessPainter extends CustomPainter {
  TightnessPainter(this.stage);
  final TightnessStage stage;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glass = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFF55707F);
    // 试管（左）：竖直，口朝上，塞着胶塞
    final tx = w * .3;
    final tw = h * .2;
    final tTop = h * .32;
    final tBottom = h * .9;
    final tube = RRect.fromRectAndCorners(
      Rect.fromLTRB(tx - tw / 2, tTop, tx + tw / 2, tBottom),
      bottomLeft: Radius.circular(tw / 2),
      bottomRight: Radius.circular(tw / 2),
    );
    canvas.drawRRect(
      tube,
      Paint()..color = const Color(0xFFE8F4FA).withValues(alpha: .8),
    );
    canvas.drawRRect(tube, glass);
    // 胶塞
    canvas.drawRect(
      Rect.fromLTWH(tx - tw / 2 - 2, tTop - h * .05, tw + 4, h * .07),
      Paint()..color = const Color(0xFFB8793C),
    );
    // 烧杯（右）：装水
    final bx = w * .72;
    final bw = h * .55;
    final bTop = h * .5;
    final bBottom = h * .9;
    final waterY = h * .62;
    canvas.drawRect(
      Rect.fromLTRB(bx - bw / 2 + 1, waterY, bx + bw / 2 - 1, bBottom - 1),
      Paint()..color = const Color(0xFF6FB6E8).withValues(alpha: .55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(bx - bw / 2, bTop)
        ..lineTo(bx - bw / 2, bBottom)
        ..lineTo(bx + bw / 2, bBottom)
        ..lineTo(bx + bw / 2, bTop),
      glass,
    );
    // 导管：从胶塞出来，向上、向右、向下伸入烧杯水中
    final px = tx;
    final dx = bx;
    final topY = h * .12;
    final endY = h * .8;
    final tubePath = Path()
      ..moveTo(px, tTop)
      ..lineTo(px, topY)
      ..lineTo(dx, topY)
      ..lineTo(dx, endY);
    canvas.drawPath(
      tubePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = const Color(0xFFB0C4CE),
    );
    canvas.drawPath(
      tubePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFFF4FAFD),
    );
    // 导管浸在水里的一段，管内与杯中水面相连，用水的颜色
    canvas.drawLine(
      Offset(dx, waterY),
      Offset(dx, endY),
      Paint()
        ..strokeWidth = 4
        ..color = const Color(0xFF6FB6E8),
    );
    switch (stage) {
      case TightnessStage.start:
        break;
      case TightnessStage.grasp:
        // 手握：试管下半部的肤色轮廓
        final hand = RRect.fromRectAndRadius(
          Rect.fromLTRB(tx - tw * .95, h * .55, tx + tw * .95, h * .82),
          const Radius.circular(14),
        );
        canvas.drawRRect(
          hand,
          Paint()..color = const Color(0xFFF2C6A0).withValues(alpha: .85),
        );
        drawLabel(
          canvas,
          '手',
          Offset(tx, h * .68),
          15,
          color: const Color(0xFF7A4A24),
        );
        // 导管口的气泡
        for (final (ox, oy, r) in [
          (-6.0, -h * .03, 5.0),
          (7.0, -h * .1, 6.0),
          (-3.0, -h * .17, 4.5),
        ]) {
          canvas.drawCircle(
            Offset(dx + ox, endY + oy),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..color = Colors.white,
          );
        }
      case TightnessStage.release:
        // 导管内水柱：烧杯水面以上的一段，用蓝色画在导管里
        canvas.drawLine(
          Offset(dx, waterY),
          Offset(dx, waterY - h * .16),
          Paint()
            ..strokeWidth = 4
            ..color = const Color(0xFF3A93DB),
        );
        drawLabel(
          canvas,
          '水柱',
          Offset(dx + h * .2, waterY - h * .1),
          14,
          weight: FontWeight.w700,
          color: const Color(0xFF2870B0),
        );
    }
    drawLabel(canvas, '试管', Offset(tx - tw * 1.3, h * .45), 13);
    drawLabel(
      canvas,
      '水',
      Offset(bx + bw / 2 - 14, bBottom - 12),
      13,
      color: const Color(0xFF2870B0),
    );
    drawLabel(canvas, '导管', Offset(w * .5, topY - 10), 13);
  }

  @override
  bool shouldRepaint(TightnessPainter old) => old.stage != stage;
}
