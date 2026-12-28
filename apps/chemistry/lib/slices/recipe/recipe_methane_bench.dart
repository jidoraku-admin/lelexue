import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的甲烷燃烧台面（第七单元课题2，课本实验 7-2）。
/// 台面状态（坐标系同 [recipeBenchSize]）：
/// - pure：0 / 1（已验纯）；lit：0 / 1（导管口已点燃）
/// - dry：0 / 1（火焰上方罩了干燥烧杯，杯壁出现水雾）
/// - lime：0 / 1（烧杯倒过来加了澄清石灰水并振荡，变浑浊）
/// - note：0 / 1（实验记录写了结论）
/// 只用 CustomPaint 静态画，柔和色，不闪烁。课本没写用量，台面不出现数字。

const Rect methanePipeZone = Rect.fromLTWH(20, 90, 110, 90);
const Rect methaneFlameZone = Rect.fromLTWH(60, 40, 70, 60);
const Rect methaneBeakerZone = Rect.fromLTWH(140, 30, 90, 150);
const Rect methaneNoteZone = Rect.fromLTWH(236, 20, 80, 70);

/// 甲烷台面各位置的热区；不认识的位置返回 null。
Rect? methaneZoneRect(String id) => switch (id) {
  'qpipe' => methanePipeZone,
  'qflame' => methaneFlameZone,
  'qbeaker' => methaneBeakerZone,
  'qnote' => methaneNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintMethaneScene(Canvas canvas, Map<String, String> st) {
  bool on(String k) => (st[k] ?? '0') == '1';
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

  // 导气管与尖嘴
  canvas.drawLine(const Offset(20, 170), const Offset(80, 170), line);
  canvas.drawLine(const Offset(80, 170), const Offset(80, 120), line);
  canvas.drawLine(const Offset(80, 120), const Offset(96, 104), line);
  text('甲烷', const Offset(24, 176), 9);
  if (on('pure')) text('已验纯', const Offset(24, 152), 8.5);

  // 火焰
  if (on('lit')) {
    final f = Path()
      ..moveTo(98, 104)
      ..cubicTo(88, 92, 92, 78, 98, 66)
      ..cubicTo(104, 78, 108, 92, 98, 104)
      ..close();
    canvas.drawPath(f, Paint()..color = const Color(0xCC6FA8DC));
  }

  // 烧杯：罩在火焰上方（口朝下）；加石灰水后倒过来（口朝上）
  final lime = on('lime');
  const cx = 185.0;
  if (on('dry') || lime) {
    final r = lime
        ? const Rect.fromLTWH(cx - 34, 100, 68, 78)
        : const Rect.fromLTWH(cx - 34, 36, 68, 78);
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.35));
    if (lime) {
      canvas.drawPath(
        Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.left, r.bottom)
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.right, r.top),
        line,
      );
      canvas.drawRect(
        Rect.fromLTWH(r.left + 1, r.bottom - 26, r.width - 2, 25),
        Paint()..color = const Color(0xCCE3E3E3),
      );
      text('石灰水变浑浊', Offset(cx - 28, r.top - 12), 8.5);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(r.left, r.bottom)
          ..lineTo(r.left, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.bottom),
        line,
      );
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
          Offset(r.left + 10 + i * 10.0, r.top + 14 + (i % 2) * 12.0),
          1.8,
          Paint()..color = const Color(0xFF8FB8D8),
        );
      }
      text('杯壁出现水雾', Offset(cx - 28, r.bottom + 6), 8.5);
    }
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(238, 24, 76, 58),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line..strokeWidth = 1.6);
  text('实验记录', const Offset(244, 28), 8.5);
  if (on('note')) {
    text('生成水', const Offset(244, 46), 8.5);
    text('生成二氧化碳', const Offset(244, 60), 8.5);
  }
}
