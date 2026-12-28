import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的铁丝在氧气中燃烧台面（课本第二单元课题2 实验 2-4）：
/// 两根光亮细铁丝盘成螺旋，第一根在酒精灯上烧只红热不燃烧；第二根下端系火柴，点燃火柴、
/// 等火柴快燃尽时伸进预先放了水的氧气瓶，剧烈燃烧、火星四射、生成黑色固体。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - wire：0 / 1（取了光亮细铁丝并盘成螺旋）
/// - heat：0 / 1（第一根在酒精灯上烧，红热、没有燃烧）
/// - match：0 / 1（第二根铁丝下端系上了火柴）
/// - water：0 / 1（氧气瓶里预先放了少量水）
/// - lit：0 / 1（火柴被点燃）；inJar：0 / 1（铁丝伸进了氧气瓶，剧烈燃烧）
/// - note：0 / 1（实验记录写了结论）
/// 课本没写为什么瓶里放水、为什么等火柴快燃尽，这些在提示里按科学补充，不标成课本原话。
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect ironWireZone = Rect.fromLTWH(4, 36, 80, 62);
const Rect ironLampZone = Rect.fromLTWH(8, 112, 64, 64);
const Rect ironMatchZone = Rect.fromLTWH(92, 36, 50, 50);
const Rect ironBottleZone = Rect.fromLTWH(150, 56, 80, 120);
const Rect ironNoteZone = Rect.fromLTWH(240, 8, 74, 60);

/// 铁丝燃烧台面各位置的热区；不认识的位置返回 null。
Rect? ironZoneRect(String id) => switch (id) {
  'iWire' => ironWireZone,
  'iLamp' => ironLampZone,
  'iMatch' => ironMatchZone,
  'iBottle' => ironBottleZone,
  'iNote' => ironNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintIronScene(Canvas canvas, Map<String, String> st) {
  String s(String k) => st[k] ?? '0';
  final line = Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void text(String t, Offset at, [double size = 9]) {
    TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: _ink,
            fontSize: size,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, at);
  }

  final inJar = s('inJar') == '1';
  final lit = s('lit') == '1';

  // 氧气瓶：x 160..220，y 70..176；预先放了水时底部有一层水。
  const bottle = Rect.fromLTWH(160, 70, 60, 106);
  canvas.drawRect(bottle, Paint()..color = _glass.withValues(alpha: 0.28));
  if (s('water') == '1') {
    canvas.drawRect(
      const Rect.fromLTWH(160, 156, 60, 20),
      Paint()..color = const Color(0x884FA3D9),
    );
  }
  canvas.drawRect(bottle, line);
  text('氧气瓶', const Offset(168, 178));

  // 铁丝螺旋（竖向的折线）
  void coil(Offset top, double len, Color c) {
    final p = Path()..moveTo(top.dx, top.dy);
    for (var i = 0; i < 6; i++) {
      final y = top.dy + len * (i + 1) / 6;
      p.lineTo(top.dx + (i.isEven ? 8 : -8), y - len / 12);
      p.lineTo(top.dx, y);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // 酒精灯
  final lamp = RRect.fromRectAndRadius(
    const Rect.fromLTWH(22, 148, 36, 24),
    const Radius.circular(6),
  );
  canvas.drawRRect(lamp, Paint()..color = _glass.withValues(alpha: 0.4));
  canvas.drawRRect(lamp, line);
  text('酒精灯', const Offset(20, 174));

  final wire = s('wire') == '1';
  final heated = s('heat') == '1';
  final hasMatch = s('match') == '1';
  if (wire && !heated) {
    coil(const Offset(30, 44), 46, const Color(0xFF9AA5AE));
    text('铁丝', const Offset(40, 80));
  }
  if (heated) {
    // 第一根铁丝在火焰上方红热，但没有燃烧：只画红色的铁丝，不画火星。
    canvas.drawOval(
      const Rect.fromLTWH(34, 128, 12, 20),
      Paint()..color = const Color(0xCCFFB74D),
    );
    coil(const Offset(40, 100), 28, const Color(0xFFE57373));
    text('红热', const Offset(52, 104));
  }

  // 第二根铁丝：下端系火柴；伸进瓶后在瓶里剧烈燃烧。
  if (hasMatch) {
    final top = inJar ? const Offset(190, 74) : const Offset(114, 40);
    coil(top, 40, const Color(0xFF9AA5AE));
    final tip = top + const Offset(0, 44);
    canvas.drawLine(tip, tip + const Offset(0, 12), line..strokeWidth = 3);
    line.strokeWidth = 2.2;
    if (lit && !inJar) {
      canvas.drawCircle(
        tip + const Offset(0, 14),
        4,
        Paint()..color = const Color(0xCCFFB74D),
      );
    }
    if (inJar) {
      // 剧烈燃烧、火星四射：几个小圆点，柔和色，不闪烁。
      const sparks = [
        Offset(176, 112),
        Offset(204, 118),
        Offset(182, 134),
        Offset(200, 140),
        Offset(190, 104),
        Offset(170, 124),
        Offset(208, 104),
      ];
      for (final p in sparks) {
        canvas.drawCircle(p, 2.4, Paint()..color = const Color(0xFFFFB74D));
      }
      canvas.drawCircle(
        const Offset(190, 122),
        6,
        Paint()..color = const Color(0xCCFFE082),
      );
      // 生成的黑色固体落在瓶底的水里
      canvas.drawCircle(
        const Offset(186, 164),
        3,
        Paint()..color = const Color(0xFF37474F),
      );
      canvas.drawCircle(
        const Offset(196, 166),
        2.4,
        Paint()..color = const Color(0xFF37474F),
      );
      text('黑色固体', const Offset(222, 150));
    }
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(246, 12, 62, 50),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line);
  text('实验记录', const Offset(252, 16));
  if (s('note') == '1') {
    for (var i = 0; i < 2; i++) {
      canvas.drawLine(
        Offset(252, 36 + i * 10.0),
        Offset(302, 36 + i * 10.0),
        line..strokeWidth = 1.2,
      );
    }
    line.strokeWidth = 2.2;
  }
}
