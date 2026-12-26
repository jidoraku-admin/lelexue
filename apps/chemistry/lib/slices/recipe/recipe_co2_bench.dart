import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的二氧化碳制取台面（锥形瓶、长颈漏斗、双孔塞、导管，向上排空气法收集，右边是澄清石灰水）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - conn：0 / 1（仪器已连接好：双孔塞塞紧，长颈漏斗和导管插好）
/// - bubbles：none / check（气密性检查，导管口有气泡）/ steady（反应产生气泡）
/// - flask：empty / marble（放了大理石）；acid：0 / 1（稀盐酸加到没过漏斗下端）
/// - pipe：out（导管口在集气瓶外）/ bottom（导管伸到集气瓶底）
/// - jar：none / gas（正在收集）/ full（已满）/ capped（盖好玻璃片，正放）
/// - test：none / out（燃着木条在瓶口熄灭）
/// - lime：none / poured（往瓶里倒了澄清石灰水）/ turbid（盖片振荡后变浑浊）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect co2FlaskZone = Rect.fromLTWH(34, 108, 72, 68);
const Rect co2FunnelZone = Rect.fromLTWH(44, 20, 40, 88);
const Rect co2JarZone = Rect.fromLTWH(188, 128, 46, 46);
const Rect co2MouthZone = Rect.fromLTWH(184, 100, 56, 28);
const Rect co2LimeZone = Rect.fromLTWH(254, 132, 52, 44);

/// 二氧化碳台面各位置的热区；不认识的位置返回 null。
Rect? co2ZoneRect(String id) => switch (id) {
  'cflask' => co2FlaskZone,
  'cfunnel' => co2FunnelZone,
  'cjar' => co2JarZone,
  'cmouth' => co2MouthZone,
  'clime' => co2LimeZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _acid = Color(0x66B9E0C0);

void paintCo2Scene(Canvas canvas, Map<String, String> st) {
  String s(String k, String d) => st[k] ?? d;
  final line = Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void text(String t, Offset at, [double size = 10]) {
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

  final conn = s('conn', '0') == '1';
  final acid = s('acid', '0') == '1';
  final flask = s('flask', 'empty');
  final bubbles = s('bubbles', 'none');
  final pipe = s('pipe', 'out');
  final jar = s('jar', 'none');
  final test = s('test', 'none');
  final lime = s('lime', 'none');
  // 收集完、盖好玻璃片后导管已撤走。
  final pipeOn = jar == 'none' || jar == 'gas' || jar == 'full';

  // 锥形瓶
  final body = Path()
    ..moveTo(62, 122)
    ..lineTo(62, 134)
    ..lineTo(44, 172)
    ..lineTo(96, 172)
    ..lineTo(78, 134)
    ..lineTo(78, 122);
  canvas.drawPath(body, Paint()..color = _glass.withValues(alpha: 0.3));
  if (acid) {
    final liquid = Path()
      ..moveTo(51, 158)
      ..lineTo(89, 158)
      ..lineTo(96, 172)
      ..lineTo(44, 172)
      ..close();
    canvas.drawPath(liquid, Paint()..color = _acid);
    text('稀盐酸', const Offset(50, 160), 9);
  }
  if (flask == 'marble') {
    for (final o in const [Offset(56, 168), Offset(66, 166), Offset(77, 168)]) {
      canvas.drawCircle(o, 3.4, Paint()..color = const Color(0xFFC9C4BA));
    }
  }
  canvas.drawPath(body, line);
  if (flask == 'marble') text('大理石', const Offset(48, 176), 9);

  // 双孔塞、长颈漏斗、导管
  if (conn) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 112, 24, 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFB98B5E),
    );
    // 长颈漏斗：下端要伸到液面以下
    canvas.drawLine(const Offset(64, 46), const Offset(64, 166), line);
    final cone = Path()
      ..moveTo(52, 30)
      ..lineTo(76, 30)
      ..lineTo(64, 46)
      ..close();
    canvas.drawPath(cone, Paint()..color = _glass.withValues(alpha: 0.5));
    canvas.drawPath(cone, line);
    text('长颈漏斗', const Offset(2, 28), 9);
    // 导管
    final end = pipe == 'bottom'
        ? const Offset(210, 168)
        : const Offset(210, 112);
    final route = Path()
      ..moveTo(76, 118)
      ..lineTo(76, 104)
      ..lineTo(210, 104)
      ..lineTo(end.dx, end.dy);
    if (pipeOn) {
      canvas.drawPath(
        route,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        route,
        Paint()
          ..color = const Color(0xFFF6F9FB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }
  if (bubbles != 'none' && conn) {
    final n = bubbles == 'steady' ? 4 : 2;
    for (var i = 0; i < n; i++) {
      final c = Offset(60 + i * 6.0, 160 - i * 5.0);
      canvas.drawCircle(c, 2.2, Paint()..color = Colors.white);
      canvas.drawCircle(c, 2.2, line..strokeWidth = 1);
    }
    line.strokeWidth = 2.2;
    if (bubbles == 'check') text('导管口有气泡', const Offset(112, 90), 9);
    if (bubbles == 'steady') text('产生气泡', const Offset(104, 120), 9);
  }

  // 集气瓶（口朝上，向上排空气法）
  const jarRect = Rect.fromLTWH(194, 124, 32, 48);
  canvas.drawRect(jarRect, Paint()..color = _glass.withValues(alpha: 0.3));
  if (jar == 'gas' || jar == 'full' || jar == 'capped') {
    final top = jar == 'gas' ? 148.0 : 126.0;
    canvas.drawRect(
      Rect.fromLTRB(194, top, 226, 172),
      Paint()..color = const Color(0x55B5BDC4),
    );
    text('二氧化碳', const Offset(193, 158), 8);
  }
  canvas.drawRect(jarRect, line);
  if (jar == 'capped') {
    canvas.drawLine(const Offset(190, 124), const Offset(230, 124), line);
  }
  if (jar == 'capped' && lime != 'none') {
    final turbid = lime == 'turbid';
    canvas.drawRect(
      Rect.fromLTRB(194, 140, 226, 172),
      Paint()
        ..color = turbid ? const Color(0xF2F6F2EA) : const Color(0xAA9AD3EE),
    );
    canvas.drawRect(jarRect, line);
    if (turbid) {
      // 振荡的弧线
      for (final dx in [-1.0, 1.0]) {
        final x = dx < 0 ? 188.0 : 232.0;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 148), width: 8, height: 24),
          dx < 0 ? 1.57 : -1.57,
          3.14,
          false,
          line..strokeWidth = 1.2,
        );
      }
      line.strokeWidth = 2.2;
    }
    text(turbid ? '石灰水变浑浊（乳白色）' : '倒入石灰水（澄清）', const Offset(168, 108), 9);
  }
  if (test == 'out' && jar == 'full') {
    canvas.drawLine(
      const Offset(238, 100),
      const Offset(212, 118),
      Paint()
        ..color = const Color(0xFF9C6B3F)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    text('木条在瓶口熄灭：已满', const Offset(176, 84), 9);
  }

  // 澄清石灰水
  const cup = Rect.fromLTWH(266, 142, 32, 30);
  final poured = lime != 'none';
  canvas.drawRect(
    Rect.fromLTRB(266, poured ? 164 : 142, 298, 172),
    Paint()..color = const Color(0x44CFE8F4),
  );
  canvas.drawRect(cup, line);
  text('澄清石灰水', const Offset(256, 128), 9);

  // 桌面标注
  text('向上排空气法', const Offset(190, 176), 9);
}
