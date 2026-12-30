// 化学课页「学」第一屏的情境舞台（C-IN-337）：背景是情景图（按 SceneAssets 登记取图，
// 图未到位时先用主题色），实验装置、微观粒子这类要求精确的内容一律由代码画，
// 叠在舞台右侧中下部的空位上（图里不画装置）。没有登记装置的课只出背景。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../lab_art/lab_art.dart';

/// 舞台设计宽高（像素），叠加物按它换算比例，与数学舞台同尺寸。
const double kStageW = 960;
const double kStageH = 400;

/// 装置所在区域占舞台宽高的比例：右侧中下部。
const Rect kApparatusArea = Rect.fromLTRB(0.50, 0.30, 0.97, 0.97);

/// 哪些课要叠装置（课 id 如 u02.l3）。新增课只需在这里加一行并写对应的 painter。
const Map<String, ApparatusKind> kStageApparatus = {
  'u02.l3': ApparatusKind.heatSolidWaterCollect,
};

enum ApparatusKind { heatSolidWaterCollect }

/// 舞台：[background] 为情景图（可空），[lessonId] 如 u02.l3。
class ChemLessonStage extends StatelessWidget {
  const ChemLessonStage({super.key, required this.lessonId, this.background});

  final String lessonId;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final kind = kStageApparatus[lessonId];
    return LayoutBuilder(
      builder: (context, box) {
        const ratio = kStageW / kStageH;
        final maxH = box.hasBoundedHeight ? box.maxHeight : double.infinity;
        final sw = math.min(box.maxWidth, maxH * ratio);
        return Align(
          child: SizedBox(
            key: const Key('chem-stage-box'),
            width: sw,
            height: sw / ratio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  background ??
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFD9F2E3), Color(0xFFB9E4CF)],
                          ),
                        ),
                      ),
                  if (kind != null)
                    Positioned.fromRelativeRect(
                      rect: RelativeRect.fromLTRB(
                        kApparatusArea.left * sw,
                        kApparatusArea.top * sw / ratio,
                        (1 - kApparatusArea.right) * sw,
                        (1 - kApparatusArea.bottom) * sw / ratio,
                      ),
                      child: CustomPaint(
                        key: Key('chem-stage-apparatus-${kind.name}'),
                        painter: _ApparatusPainter(kind),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ApparatusPainter extends CustomPainter {
  _ApparatusPainter(this.kind);
  final ApparatusKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case ApparatusKind.heatSolidWaterCollect:
        _heatSolidWater(canvas, size);
    }
  }

  /// 固体加热、排水法收集：试管（口略向下）+ 酒精灯 + 导管 + 水槽里倒扣的集气瓶。
  void _heatSolidWater(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ink = Paint()
      ..color = labInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, h * 0.012)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // 水槽（右下）
    final trough = Rect.fromLTWH(w * 0.42, h * 0.74, w * 0.56, h * 0.24);
    final troughRR = RRect.fromRectAndCorners(
      trough,
      bottomLeft: Radius.circular(h * .05),
      bottomRight: Radius.circular(h * .05),
    );
    canvas.drawRRect(troughRR, Paint()..color = const Color(0x44FFFFFF));
    final water = Rect.fromLTRB(
      trough.left,
      trough.top + trough.height * .22,
      trough.right,
      trough.bottom,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        water,
        bottomLeft: Radius.circular(h * .05),
        bottomRight: Radius.circular(h * .05),
      ),
      Paint()..color = labWater.withValues(alpha: .75),
    );
    canvas.drawRRect(troughRR, ink);
    // 集气瓶：倒扣在水槽里，瓶口朝下浸在水面下，瓶内充满水（口朝下，不画瓶底线）
    final jar = Rect.fromLTWH(w * 0.64, h * 0.26, w * 0.22, h * 0.60);
    final jarRR = RRect.fromRectAndCorners(
      jar,
      topLeft: Radius.circular(h * .06),
      topRight: Radius.circular(h * .06),
    );
    canvas.drawRRect(jarRR, Paint()..color = labWater.withValues(alpha: .8));
    final jarLine = Path()
      ..moveTo(jar.left, jar.bottom)
      ..lineTo(jar.left, jar.top + h * .06)
      ..arcToPoint(
        Offset(jar.left + h * .06, jar.top),
        radius: Radius.circular(h * .06),
      )
      ..lineTo(jar.right - h * .06, jar.top)
      ..arcToPoint(
        Offset(jar.right, jar.top + h * .06),
        radius: Radius.circular(h * .06),
      )
      ..lineTo(jar.right, jar.bottom);
    canvas.drawPath(jarLine, ink);
    // 酒精灯（左下，火焰对着试管底部）
    final lamp = Rect.fromLTWH(w * -0.02, h * 0.62, w * 0.2, h * 0.36);
    paintInstrument(canvas, LabInstrument.lamp, lamp, flame: true);
    // 试管：倾斜放置，管口略向下
    final tubeCenter = Offset(w * 0.17, h * 0.40);
    final tubeLen = h * .62;
    const ang = math.pi / 2 + 0.22;
    canvas.save();
    canvas.translate(tubeCenter.dx, tubeCenter.dy);
    canvas.rotate(ang);
    paintInstrument(
      canvas,
      LabInstrument.tube,
      Rect.fromCenter(center: Offset.zero, width: h * .20, height: tubeLen),
      liquid: const Color(0xFFB07A45),
      fill: .18,
    );
    canvas.restore();
    // 导管：从试管口出来，向右、向下，再向上伸进倒扣集气瓶的瓶口
    final mouth =
        tubeCenter + Offset(math.sin(ang), -math.cos(ang)) * (tubeLen / 2);
    final inX = jar.center.dx;
    final path = Path()
      ..moveTo(mouth.dx, mouth.dy)
      ..lineTo(mouth.dx + w * .05, mouth.dy + h * .01)
      ..lineTo(w * 0.52, h * 0.88)
      ..lineTo(inX, h * 0.88)
      ..lineTo(inX, jar.bottom - h * .22);
    canvas.drawPath(path, ink..strokeWidth = math.max(3, h * 0.018));
    final inlet = Offset(inX, jar.bottom - h * .22);
    // 集气瓶口冒出的气泡
    final bub = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(
          inlet.dx - w * .01 + i * w * .01,
          inlet.dy - h * (.04 + i * .07),
        ),
        h * .018,
        bub,
      );
    }
  }

  @override
  bool shouldRepaint(_ApparatusPainter o) => o.kind != kind;
}
