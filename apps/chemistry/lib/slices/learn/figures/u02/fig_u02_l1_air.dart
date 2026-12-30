// u02.l1 第 2、3 屏：空气的组成与红磷测氧气含量。
// 第 2 屏：空气成分的体积分数（课本 P37，书页 30）：氮气约 78%，氧气约 21%，
//   稀有气体约 0.94%，二氧化碳约 0.04%，其他约 0.02%；100 个小方格代表空气体积的 100 份。
// 第 3 屏：测定氧气含量（课本 P38，书页 31）：红磷在密闭容器里燃烧消耗氧气，压强变小，
//   进入容器的水的体积就是消耗的氧气的体积，约占容器内原有空气的五分之一。
import 'package:material_ui/material_ui.dart';

import '../../../../content/atom_palette.dart';
import '../atom_draw.dart';
import '../figure_kit.dart';

/// 100 份空气里各成分的份数（体积分数取整，其余并入「其他」）。
const List<({String name, int parts, Color color})> kAirParts = [
  (name: '氮气 约 78%', parts: 78, color: Color(0xFF4C7BE0)),
  (name: '氧气 约 21%', parts: 21, color: Color(0xFFE5534B)),
  (name: '稀有气体、二氧化碳等 约 1%', parts: 1, color: Color(0xFFA9B2BD)),
];

class AirCompositionFigure extends StatefulWidget {
  const AirCompositionFigure({super.key});

  @override
  State<AirCompositionFigure> createState() => _AirCompositionFigureState();
}

class _AirCompositionFigureState extends State<AirCompositionFigure> {
  int? picked;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-air-composition'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: '示意图：10×10 个小方格代表 100 份空气，点下面的标签看各占多少份',
          child: CustomPaint(
            painter: _AirPainter(picked),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < kAirParts.length; i++)
              ChoiceChip(
                label: Text(kAirParts[i].name),
                avatar: CircleAvatar(
                  backgroundColor: kAirParts[i].color,
                  radius: 6,
                ),
                selected: picked == i,
                onSelected: (_) =>
                    setState(() => picked = picked == i ? null : i),
              ),
          ],
        ),
      ],
    );
  }
}

class _AirPainter extends CustomPainter {
  _AirPainter(this.picked);
  final int? picked;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cell = h * .078;
    final left = 0.5 * w - cell * 5;
    final top = 0.5 * h - cell * 5;
    var idx = 0;
    for (var p = 0; p < kAirParts.length; p++) {
      for (var i = 0; i < kAirParts[p].parts; i++, idx++) {
        final r = Rect.fromLTWH(
          left + (idx % 10) * cell + 1,
          top + (idx ~/ 10) * cell + 1,
          cell - 2,
          cell - 2,
        );
        final on = picked == null || picked == p;
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(3)),
          Paint()..color = kAirParts[p].color.withValues(alpha: on ? 1 : .25),
        );
      }
    }
    if (picked != null) {
      drawLabel(
        canvas,
        '${kAirParts[picked!].parts} 份',
        Offset(0.86 * w, 0.5 * h),
        h * .1 + 3,
        weight: FontWeight.w700,
        color: kAirParts[picked!].color,
      );
    }
  }

  @override
  bool shouldRepaint(_AirPainter old) => old.picked != picked;
}

/// 红磷测氧：反应进度 [t]（0～1），进入集气瓶的水占瓶内空气体积的比例。
double waterRise(double t) => 0.2 * t.clamp(0, 1);

class PhosphorusAirFigure extends StatefulWidget {
  const PhosphorusAirFigure({super.key});

  @override
  State<PhosphorusAirFigure> createState() => PhosphorusAirFigureState();
}

class PhosphorusAirFigureState extends State<PhosphorusAirFigure> {
  double t = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fig-phosphorus-air'),
      mainAxisSize: MainAxisSize.min,
      children: [
        FigurePanel(
          ratio: 1.9,
          caption: t == 0
              ? '示意图：燃烧匙里放着红磷，瓶里是空气。拖动「反应」开始燃烧'
              : (t < 1
                    ? '红磷燃烧消耗瓶里的氧气，瓶内气压变小，水被压入瓶中'
                    : '冷却后，进入瓶中的水约占瓶内空气体积的 1/5，就是被消耗的氧气的体积'),
          child: CustomPaint(
            painter: _PhosphorusPainter(t),
            child: const SizedBox.expand(),
          ),
        ),
        FigureSlider(
          label: '反应',
          value: t,
          display: t == 0 ? '未点燃' : (t < 1 ? '燃烧中' : '冷却后'),
          onChanged: (v) => setState(() => t = v),
        ),
      ],
    );
  }
}

class _PhosphorusPainter extends CustomPainter {
  _PhosphorusPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const edge = Color(0xFF7F9ABF);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = edge;
    // 水槽
    final tank = Rect.fromLTRB(0.18 * w, 0.62 * h, 0.82 * w, 0.92 * h);
    canvas.drawRect(tank, Paint()..color = const Color(0x889ED8F5));
    canvas.drawRect(tank, line);
    // 集气瓶：瓶口朝下，瓶底在上；瓶口在水面以下
    final bottle = Rect.fromLTRB(0.36 * w, 0.08 * h, 0.64 * w, 0.78 * h);
    final waterLine = tank.top; // 槽里水面
    // 瓶内：五等份是从水面到瓶底的空气体积
    final airTop = bottle.top;
    final airH = waterLine - airTop;
    final inside = Rect.fromLTRB(
      bottle.left,
      airTop,
      bottle.right,
      bottle.bottom,
    );
    canvas.drawRect(inside, Paint()..color = const Color(0x22FFFFFF));
    // 瓶内水位：从水面线向上升 waterRise(t) 的空气高度
    final rise = airH * waterRise(t);
    canvas.drawRect(
      Rect.fromLTRB(bottle.left, waterLine - rise, bottle.right, bottle.bottom),
      Paint()..color = const Color(0x889ED8F5),
    );
    // 五等份刻度（从水面线向上数）
    for (var i = 1; i <= 5; i++) {
      final y = waterLine - airH * i / 5;
      canvas.drawLine(
        Offset(bottle.left, y),
        Offset(bottle.left + 0.04 * w, y),
        Paint()
          ..color = const Color(0xFF3D4A5C)
          ..strokeWidth = 1.6,
      );
      drawLabel(
        canvas,
        '$i',
        Offset(bottle.right + 0.025 * w, y + 0.5 * airH / 5 * .0),
        h * .05 + 2,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(bottle.left, bottle.bottom)
        ..lineTo(bottle.left, airTop + 10)
        ..quadraticBezierTo(bottle.left, airTop, bottle.left + 10, airTop)
        ..lineTo(bottle.right - 10, airTop)
        ..quadraticBezierTo(bottle.right, airTop, bottle.right, airTop + 10)
        ..lineTo(bottle.right, bottle.bottom),
      line,
    );
    // 燃烧匙里的红磷（红磷颜色 FF9F1C 是磷的统一色），在水面线上方
    final spoon = Offset(0.5 * w, waterLine - airH * 0.33);
    canvas.drawLine(
      spoon,
      Offset(0.5 * w, bottle.bottom - 0.02 * h),
      Paint()
        ..color = const Color(0xFF6F7C92)
        ..strokeWidth = 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: spoon, width: 0.09 * w, height: 0.03 * h),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF6F7C92),
    );
    if (t > 0 && t < 1) {
      // 火焰与白烟
      canvas.drawOval(
        Rect.fromCenter(
          center: spoon.translate(0, -0.05 * h),
          width: 0.04 * w,
          height: 0.09 * h,
        ),
        Paint()..color = const Color(0xFFFFB347),
      );
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          Offset(
            0.42 * w + i * 0.04 * w,
            airTop + 0.12 * h + (i.isEven ? 0.05 * h : 0),
          ),
          0.02 * w + 2,
          Paint()..color = const Color(0x99FFFFFF),
        );
      }
    }
    canvas.drawCircle(
      spoon.translate(0, -0.012 * h),
      0.012 * w + 2,
      Paint()..color = atomColorOf('P'),
    );
    drawLabel(canvas, '红磷', Offset(0.75 * w, spoon.dy), h * .055 + 2);
    drawLabel(canvas, '水', Offset(0.12 * w, 0.8 * h), h * .055 + 2);
  }

  @override
  bool shouldRepaint(_PhosphorusPainter old) => old.t != t;
}
