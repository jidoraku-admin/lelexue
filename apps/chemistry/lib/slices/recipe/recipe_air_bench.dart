import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的测定空气里氧气含量台面（课本第二单元课题1「思考与讨论」，图 2-4：
/// 集气瓶、带燃烧匙和导管的瓶塞、中间用弹簧夹夹住的乳胶管、装水的烧杯、酒精灯）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - water：0 / 1（集气瓶里加了少量水）；mark：0 / 1（水面上方分成 5 等份并做了标记）
/// - clamp：0 / 1（弹簧夹夹紧了乳胶管）；open：0 / 1（打开了弹簧夹）
/// - phos：0 / 1（燃烧匙里放了足量红磷）；lit：0 / 1（红磷被点燃，正在燃烧）
/// - inJar：0 / 1（燃烧匙伸进了瓶里）；sealed：0 / 1（塞紧了瓶塞）；cool：0 / 1（红磷熄灭、冷却到室温）
/// - note：0 / 1（实验记录写了结论）
/// 打开弹簧夹后，烧杯里的水被吸进集气瓶，瓶里水面升到 5 等份中的第 1 格附近（与课本说的
/// 氧气约占空气体积 21% 一致，课本没有写具体升到第几格，这一格是画面演示）。
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect airJarZone = Rect.fromLTWH(104, 92, 64, 84);
const Rect airStopperZone = Rect.fromLTWH(104, 58, 64, 32);
const Rect airClampZone = Rect.fromLTWH(184, 48, 44, 36);
const Rect airSpoonZone = Rect.fromLTWH(6, 58, 78, 54);
const Rect airLampZone = Rect.fromLTWH(10, 120, 64, 56);
const Rect airBeakerZone = Rect.fromLTWH(236, 112, 72, 64);
const Rect airNoteZone = Rect.fromLTWH(258, 4, 58, 52);

/// 测氧气含量台面各位置的热区；不认识的位置返回 null。
Rect? airZoneRect(String id) => switch (id) {
  'aJar' => airJarZone,
  'aStopper' => airStopperZone,
  'aClamp' => airClampZone,
  'aSpoon' => airSpoonZone,
  'aLamp' => airLampZone,
  'aBeaker' => airBeakerZone,
  'aNote' => airNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _water = Color(0x884FA3D9);

void paintAirScene(Canvas canvas, Map<String, String> st) {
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

  final hasWater = s('water') == '1';
  final marked = s('mark') == '1';
  final clamped = s('clamp') == '1';
  final opened = s('open') == '1';
  final lit = s('lit') == '1';
  final inJar = s('inJar') == '1';
  final sealed = s('sealed') == '1';
  final cooled = s('cool') == '1';

  // 集气瓶：内腔 x 110..162，y 96..176；水面初始在 y=164（瓶里原有少量水），
  // 水面上方到瓶塞的空间（y 96..164，共 68）分成 5 等份，每份 13.6。
  const jar = Rect.fromLTWH(110, 96, 52, 80);
  const baseY = 164.0;
  const unit = 13.6;
  final level = (opened && cooled) ? baseY - unit : baseY;
  canvas.drawRect(jar, Paint()..color = _glass.withValues(alpha: 0.28));
  if (hasWater) {
    canvas.drawRect(
      Rect.fromLTRB(jar.left, level, jar.right, jar.bottom),
      Paint()..color = _water,
    );
  }
  if (marked) {
    for (var i = 1; i <= 4; i++) {
      final y = baseY - unit * i;
      canvas.drawLine(
        Offset(jar.left, y),
        Offset(jar.left + 12, y),
        line..strokeWidth = 1.4,
      );
    }
    line.strokeWidth = 2.2;
    text('5 等份', Offset(jar.left - 32, 118));
  }
  canvas.drawRect(jar, line);

  // 瓶塞（塞紧后才画在瓶口上；没塞时瓶口敞开）
  if (sealed) {
    canvas.drawRect(
      const Rect.fromLTWH(106, 84, 60, 12),
      Paint()..color = const Color(0xFFD9B38C),
    );
    canvas.drawRect(const Rect.fromLTWH(106, 84, 60, 12), line);
  }

  // 燃烧匙：塞紧前在左边的酒精灯上方；伸进瓶后在瓶里。
  void spoon(Offset c) {
    canvas.drawLine(c + const Offset(-22, -6), c + const Offset(14, 0), line);
    canvas.drawRect(
      Rect.fromCenter(center: c + const Offset(14, 5), width: 16, height: 8),
      line,
    );
    if (s('phos') == '1') {
      canvas.drawCircle(
        c + const Offset(14, 1),
        4,
        Paint()..color = const Color(0xFFC0392B),
      );
    }
  }

  if (!inJar) {
    spoon(const Offset(44, 90));
    if (lit) {
      canvas.drawCircle(
        const Offset(58, 80),
        5,
        Paint()..color = const Color(0xCCFFB74D),
      );
    }
  } else {
    spoon(const Offset(134, 118));
    if (lit && !cooled) {
      // 红磷燃烧：只画浅色烟团与火苗，不加文字，课本没写这一现象。
      canvas.drawCircle(
        const Offset(140, 108),
        12,
        Paint()..color = const Color(0x44FFFFFF),
      );
      canvas.drawCircle(
        const Offset(148, 114),
        4,
        Paint()..color = const Color(0xCCFFB74D),
      );
    }
  }

  // 酒精灯
  final lamp = RRect.fromRectAndRadius(
    const Rect.fromLTWH(22, 144, 36, 28),
    const Radius.circular(6),
  );
  canvas.drawRRect(lamp, Paint()..color = _glass.withValues(alpha: 0.4));
  canvas.drawRRect(lamp, line);
  text('酒精灯', const Offset(20, 174));
  if (lit && !inJar) {
    canvas.drawOval(
      const Rect.fromLTWH(34, 126, 12, 18),
      Paint()..color = const Color(0xCCFFB74D),
    );
  }

  // 导管与乳胶管：从瓶塞穿出，向右经弹簧夹，伸进烧杯（出口在水面以下）。
  final tube = Path()
    ..moveTo(150, 90)
    ..lineTo(150, 64)
    ..lineTo(260, 64)
    ..lineTo(260, 150);
  canvas.drawPath(tube, line..strokeWidth = 3);
  line.strokeWidth = 2.2;
  // 弹簧夹
  final clampRect = const Rect.fromLTWH(194, 56, 18, 16);
  if (clamped && !opened) {
    canvas.drawRect(clampRect, Paint()..color = const Color(0xFFB0BEC5));
    canvas.drawRect(clampRect, line);
  } else if (opened) {
    // 打开后弹簧夹挂在旁边
    canvas.drawRect(
      const Rect.fromLTWH(194, 40, 18, 12),
      Paint()..color = const Color(0xFFB0BEC5),
    );
    canvas.drawRect(const Rect.fromLTWH(194, 40, 18, 12), line);
  }
  text('弹簧夹', const Offset(190, 74));

  // 烧杯：杯里的水，打开弹簧夹后水被吸进集气瓶，杯里水面下降。
  const beaker = Rect.fromLTWH(240, 128, 40, 48);
  canvas.drawRect(beaker, Paint()..color = _glass.withValues(alpha: 0.3));
  final beakerTop = (opened && cooled) ? 142.0 : 136.0;
  canvas.drawRect(
    Rect.fromLTRB(beaker.left, beakerTop, beaker.right, beaker.bottom),
    Paint()..color = _water,
  );
  canvas.drawRect(beaker, line);
  text('烧杯', const Offset(250, 178));

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(262, 6, 52, 46),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line);
  text('实验记录', const Offset(266, 9));
  if (s('note') == '1') {
    for (var i = 0; i < 2; i++) {
      canvas.drawLine(
        Offset(268, 28 + i * 10.0),
        Offset(308, 28 + i * 10.0),
        line..strokeWidth = 1.2,
      );
    }
    line.strokeWidth = 2.2;
  }
}
