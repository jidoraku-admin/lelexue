import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的灭火原理台面（第七单元课题1，课本灭火实验：三支燃着的蜡烛，一支用烧杯扣住；
/// 另两支分别放进烧杯，其中一个再加适量碳酸钠溶液和盐酸，比较并用灭火原理解释）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - l1 / l2 / l3：0 / 1（第一、二、三支蜡烛已点燃）
/// - c1：open / cover（第一支用烧杯扣住）；c2：open / in（第二支放进烧杯，敞口）
/// - c3：open / in（第三支放进烧杯）；acid：0 / 1（烧杯里加了碳酸钠溶液和盐酸，冒气泡）
/// - note：0 / 1 / 2（实验记录写了几条）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。课本没写用量，台面不出现数字。

const Rect candleC1Zone = Rect.fromLTWH(10, 56, 90, 120);
const Rect candleC2Zone = Rect.fromLTWH(115, 56, 90, 120);
const Rect candleC3Zone = Rect.fromLTWH(220, 56, 90, 120);
const Rect candleNoteZone = Rect.fromLTWH(96, 2, 128, 40);

/// 灭火台面各位置的热区；不认识的位置返回 null。
Rect? candleZoneRect(String id) => switch (id) {
  'kc1' => candleC1Zone,
  'kc2' => candleC2Zone,
  'kc3' => candleC3Zone,
  'knote' => candleNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintCandleScene(Canvas canvas, Map<String, String> st) {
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

  void candle(double cx, bool lit) {
    canvas.drawRect(
      Rect.fromLTWH(cx - 6, 140, 12, 34),
      Paint()..color = const Color(0xFFF6E9C8),
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - 6, 140, 12, 34),
      line..strokeWidth = 1.6,
    );
    line.strokeWidth = 2.2;
    canvas.drawLine(Offset(cx, 140), Offset(cx, 134), line..strokeWidth = 1.4);
    line.strokeWidth = 2.2;
    if (lit) {
      final f = Path()
        ..moveTo(cx, 134)
        ..cubicTo(cx - 8, 124, cx - 5, 116, cx, 108)
        ..cubicTo(cx + 5, 116, cx + 8, 124, cx, 134)
        ..close();
      canvas.drawPath(f, Paint()..color = const Color(0xCCF6A03C));
    }
  }

  // 桌上的三个位置：中心 x
  const xs = [55.0, 160.0, 265.0];
  final lit = [s('l1', '0') == '1', s('l2', '0') == '1', s('l3', '0') == '1'];
  final c1 = s('c1', 'open');
  final c2 = s('c2', 'open');
  final c3 = s('c3', 'open');
  final acid = s('acid', '0') == '1';

  // 第一支：扣上烧杯就熄灭
  candle(xs[0], lit[0] && c1 != 'cover');
  if (c1 == 'cover') {
    final r = Rect.fromLTWH(xs[0] - 34, 96, 68, 80);
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.4));
    canvas.drawRect(r, line);
    text('隔绝了空气', Offset(xs[0] - 26, 82), 8.5);
    text('熄灭', Offset(xs[0] - 10, 180 - 8), 8.5);
  }

  // 第二支：放进敞口的烧杯，空气能进来，继续燃烧
  candle(xs[1], lit[1]);
  if (c2 == 'in') {
    final r = Rect.fromLTWH(xs[1] - 34, 96, 68, 80);
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.3));
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.top),
      line,
    );
    text('敞口，继续燃烧', Offset(xs[1] - 30, 82), 8.5);
  }

  // 第三支：放进烧杯，加碳酸钠溶液和盐酸后冒出气泡，火焰熄灭
  final out3 = acid && c3 == 'in';
  candle(xs[2], lit[2] && !out3);
  if (c3 == 'in') {
    final r = Rect.fromLTWH(xs[2] - 34, 96, 68, 80);
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.3));
    if (acid) {
      canvas.drawRect(
        Rect.fromLTWH(r.left + 1, 160, 66, 14),
        Paint()..color = const Color(0x66A5D8F0),
      );
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          Offset(xs[2] - 22 + i * 14.0, 150 - (i % 2) * 12.0),
          2.4,
          line..strokeWidth = 1.2,
        );
      }
      line.strokeWidth = 2.2;
      text('二氧化碳', Offset(xs[2] - 18, 82), 8.5);
    }
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.left, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.top),
      line,
    );
  }

  text('第一支', Offset(xs[0] - 14, 8 + 40), 9);
  text('第二支', Offset(xs[1] - 14, 8 + 40), 9);
  text('第三支', Offset(xs[2] - 14, 8 + 40), 9);

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(100, 4, 120, 34),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line..strokeWidth = 1.6);
  line.strokeWidth = 2.2;
  text('实验记录', const Offset(106, 5), 8.5);
  final n = int.tryParse(s('note', '0')) ?? 0;
  if (n >= 1) text('扣住、加药的熄灭', const Offset(106, 16), 8.5);
  if (n >= 2) text('灭火：隔氧、降温、除可燃物', const Offset(106, 26), 8);
}
