import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的木炭还原氧化铜台面（第六单元课题1，课本图 6-9：试管里放混匀的木炭粉和氧化铜粉，
/// 固定在铁架台上、试管口略向下倾斜，导管通入澄清石灰水，乳胶管上有弹簧夹，酒精灯加网罩加热）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - tube：none / set（试管固定好，口略向下倾斜）；fill：none / mix（黑色混合粉末）/ red（变红）
/// - conn：0 / 1（导管插进澄清石灰水）；out：0 / 1（导管已撤出石灰水）；clamp：open / closed
/// - lamp：0 / 1；lime：clear / milky；paper：0 / 1（冷却后粉末倒在纸上）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。课本没写用量，台面不出现数字。

const Rect cuoTubeZone = Rect.fromLTWH(40, 70, 130, 60);
const Rect cuoLimeZone = Rect.fromLTWH(226, 104, 56, 72);
const Rect cuoClampZone = Rect.fromLTWH(172, 84, 52, 40);
const Rect cuoLampZone = Rect.fromLTWH(48, 128, 66, 48);
const Rect cuoPaperZone = Rect.fromLTWH(126, 144, 92, 32);

/// 木炭还原氧化铜台面各位置的热区；不认识的位置返回 null。
Rect? cuoZoneRect(String id) => switch (id) {
  'utube' => cuoTubeZone,
  'ulime' => cuoLimeZone,
  'uclamp' => cuoClampZone,
  'ulamp' => cuoLampZone,
  'upaper' => cuoPaperZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintCuoScene(Canvas canvas, Map<String, String> st) {
  String s(String k, String d) => st[k] ?? d;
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

  // 铁架台：底座 + 立杆 + 横夹
  canvas.drawLine(const Offset(30, 176), const Offset(30, 56), line);
  canvas.drawLine(const Offset(18, 176), const Offset(60, 176), line);
  canvas.drawLine(
    const Offset(30, 78),
    const Offset(100, 98),
    line..strokeWidth = 3,
  );
  line.strokeWidth = 2.2;

  // 澄清石灰水试管（右边）
  const limeTube = Rect.fromLTWH(238, 104, 30, 70);
  final milky = s('lime', 'clear') == 'milky';
  canvas.drawRect(limeTube, Paint()..color = _glass.withValues(alpha: 0.3));
  canvas.drawRect(
    const Rect.fromLTWH(238, 134, 30, 40),
    Paint()..color = milky ? const Color(0xCCEDEDE4) : const Color(0x66A5D8F0),
  );
  canvas.drawRect(limeTube, line);
  text('澄清石灰水', const Offset(224, 178 - 12), 8.5);
  if (milky) text('变浑浊', const Offset(272, 140), 8.5);

  final set = s('tube', 'none') == 'set';
  final fill = s('fill', 'none');
  final lamp = s('lamp', '0') == '1';

  if (set) {
    // 试管：左端（管底）较高，右端（管口）略向下
    const b = Offset(74, 98);
    const m = Offset(158, 112);
    final dir = (m - b) / (m - b).distance;
    final n = Offset(-dir.dy, dir.dx);
    const w = 11.0;
    final body = Path()
      ..moveTo((b + n * w).dx, (b + n * w).dy)
      ..lineTo((m + n * w).dx, (m + n * w).dy)
      ..lineTo((m - n * w).dx, (m - n * w).dy)
      ..lineTo((b - n * w).dx, (b - n * w).dy)
      ..close();
    canvas.drawPath(body, Paint()..color = _glass.withValues(alpha: 0.3));
    if (fill != 'none') {
      final c = fill == 'red'
          ? const Color(0xFFB5603C)
          : const Color(0xFF3A3A3A);
      final e = b + dir * 40;
      final p = Path()
        ..moveTo((b + n * (w - 1)).dx, (b + n * (w - 1)).dy)
        ..lineTo((e + n * (w - 1)).dx, (e + n * (w - 1)).dy)
        ..lineTo((e - n * (w - 1)).dx, (e - n * (w - 1)).dy)
        ..lineTo((b - n * (w - 1)).dx, (b - n * (w - 1)).dy)
        ..close();
      canvas.drawPath(p, Paint()..color = c);
    }
    canvas.drawPath(body, line);
    // 橡胶塞 + 导管（向右，再向下）
    canvas.drawCircle(m, 6, Paint()..color = const Color(0xFFC9814F));
    final conn = s('conn', '0') == '1';
    final out = s('out', '0') == '1';
    if (conn) {
      final tip = out ? const Offset(250, 100) : const Offset(252, 150);
      canvas.drawLine(m, const Offset(250, 112), line..strokeWidth = 2);
      canvas.drawLine(const Offset(250, 112), tip, line);
      line.strokeWidth = 2.2;
      // 乳胶管上的弹簧夹
      final closed = s('clamp', 'open') == 'closed';
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(198, closed ? 108 : 104, 14, closed ? 8 : 16),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFE4B25A),
      );
      text(closed ? '弹簧夹（夹紧）' : '弹簧夹（打开）', const Offset(172, 88), 8.5);
      if (s('lime', 'clear') == 'milky' && !out) {
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            Offset(254 + i * 3.0, 142 - i * 9.0),
            2,
            line..strokeWidth = 1,
          );
        }
        line.strokeWidth = 2.2;
      }
    } else {
      canvas.drawLine(m, const Offset(250, 112), line..strokeWidth = 2);
      line.strokeWidth = 2.2;
    }
  } else {
    text('铁架台', const Offset(36, 60), 9);
  }

  // 酒精灯（加网罩）
  if (set) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 150, 34, 24),
        const Radius.circular(5),
      ),
      Paint()..color = _glass.withValues(alpha: 0.55),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 150, 34, 24),
        const Radius.circular(5),
      ),
      line..strokeWidth = 1.6,
    );
    line.strokeWidth = 2.2;
    if (lamp) {
      final f = Path()
        ..moveTo(75, 146)
        ..cubicTo(66, 134, 70, 124, 75, 114)
        ..cubicTo(80, 124, 84, 134, 75, 146)
        ..close();
      canvas.drawPath(f, Paint()..color = const Color(0xCCF6A03C));
      canvas.drawRect(
        const Rect.fromLTWH(64, 112, 22, 8),
        Paint()
          ..color = const Color(0xFFB9B2A4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  if (fill == 'red') text('黑色粉末变红', const Offset(70, 54), 8.5);

  // 纸上的粉末（冷却后倒出）
  if (s('paper', '0') == '1') {
    canvas.drawRect(
      const Rect.fromLTWH(130, 164, 80, 10),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      const Rect.fromLTWH(130, 164, 80, 10),
      line..strokeWidth = 1.2,
    );
    line.strokeWidth = 2.2;
    canvas.drawOval(
      const Rect.fromLTWH(154, 156, 32, 10),
      Paint()..color = const Color(0xFFB5603C),
    );
    text('红色的铜', const Offset(212, 158), 8.5);
  }
}
