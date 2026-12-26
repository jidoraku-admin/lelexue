import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的燃烧条件探究台面（烧杯里约 80℃ 的热水，杯口放铜片，铜片两端分别放白磷、红磷，
/// 杯底水中另放一小块白磷，必要时用导管通入氧气）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - water：none / hot（约 80℃ 的热水）；copper：0 / 1（铜片放在杯口）
/// - wp：0 / 1（铜片上放了白磷）；rp：0 / 1（铜片上放了红磷）；under：0 / 1（水中放了白磷）
/// - look：0 / 1（看了铜片上的两处）；lookw：0 / 1（看了水中的白磷）；oxy：0 / 1（向水中白磷通入氧气）
/// - note：0 / 1 / 2（实验记录写了几条结论）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect burnBeakerZone = Rect.fromLTWH(96, 112, 132, 22);
const Rect burnUnderZone = Rect.fromLTWH(96, 138, 132, 36);
const Rect burnPlateZone = Rect.fromLTWH(74, 58, 176, 50);
const Rect burnNoteZone = Rect.fromLTWH(8, 100, 66, 70);

/// 燃烧台面各位置的热区；不认识的位置返回 null。
Rect? burnZoneRect(String id) => switch (id) {
  'bbeaker' => burnBeakerZone,
  'bunder' => burnUnderZone,
  'bplate' => burnPlateZone,
  'bnote' => burnNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _hot = Color(0x884FA8E0);

void paintBurnScene(Canvas canvas, Map<String, String> st) {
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

  void flame(Offset base, double h) {
    final p = Path()
      ..moveTo(base.dx, base.dy)
      ..cubicTo(
        base.dx - 9,
        base.dy - h * 0.4,
        base.dx - 5,
        base.dy - h * 0.8,
        base.dx,
        base.dy - h,
      )
      ..cubicTo(
        base.dx + 5,
        base.dy - h * 0.8,
        base.dx + 9,
        base.dy - h * 0.4,
        base.dx,
        base.dy,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xCCF6A03C));
    canvas.drawCircle(
      base + Offset(0, -h * 0.25),
      2.6,
      Paint()..color = const Color(0xFFFFF2B0),
    );
  }

  // 烧杯
  const beaker = Rect.fromLTWH(104, 104, 116, 68);
  canvas.drawRect(beaker, Paint()..color = _glass.withValues(alpha: 0.3));
  final hot = s('water', 'none') == 'hot';
  if (hot) {
    canvas.drawRect(
      const Rect.fromLTWH(104, 116, 116, 56),
      Paint()..color = _hot,
    );
    text('热水 80℃', const Offset(160, 116), 12);
  }
  canvas.drawRect(beaker, line);

  // 铜片（放在杯口）
  if (s('copper', '0') == '1') {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(84, 98, 156, 6),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFC9814F),
    );
    text('铜片', const Offset(208, 84), 9);
  }
  final look = s('look', '0') == '1';
  final lookW = s('lookw', '0') == '1';
  if (s('wp', '0') == '1') {
    canvas.drawCircle(
      const Offset(120, 94),
      4.5,
      Paint()..color = const Color(0xFFF3EBB8),
    );
    canvas.drawCircle(const Offset(120, 94), 4.5, line..strokeWidth = 1.2);
    line.strokeWidth = 2.2;
    text('白磷', const Offset(106, 52), 9);
    if (look) {
      flame(const Offset(120, 90), 24);
      text('燃烧', const Offset(106, 38), 9);
    }
  }
  if (s('rp', '0') == '1') {
    canvas.drawCircle(
      const Offset(188, 94),
      4.5,
      Paint()..color = const Color(0xFFB5493C),
    );
    text('红磷', const Offset(174, 70), 9);
    if (look) text('不燃烧', const Offset(170, 50), 9);
  }

  // 水中的白磷
  if (s('under', '0') == '1') {
    canvas.drawCircle(
      const Offset(150, 160),
      4.5,
      Paint()..color = const Color(0xFFF3EBB8),
    );
    canvas.drawCircle(const Offset(150, 160), 4.5, line..strokeWidth = 1.2);
    line.strokeWidth = 2.2;
    text('水中白磷', const Offset(164, 162), 9);
    if (lookW && s('oxy', '0') == '0') text('不燃烧', const Offset(164, 148), 9);
  }
  if (s('oxy', '0') == '1') {
    // 导管通入氧气，白磷在水下燃烧
    canvas.drawLine(
      const Offset(232, 60),
      const Offset(232, 120),
      line..strokeWidth = 3,
    );
    canvas.drawLine(const Offset(232, 120), const Offset(160, 156), line);
    line.strokeWidth = 2.2;
    for (var i = 0; i < 3; i++) {
      final c = Offset(152 + i * 3.0, 150 - i * 9);
      canvas.drawCircle(c, 2.2, Paint()..color = Colors.white);
      canvas.drawCircle(c, 2.2, line..strokeWidth = 1);
    }
    line.strokeWidth = 2.2;
    flame(const Offset(150, 156), 16);
    text('通入氧气，水中白磷燃烧', const Offset(120, 178), 9);
    text('氧气', const Offset(236, 70), 9);
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(14, 104, 56, 60),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line);
  text('实验记录', const Offset(18, 108), 9);
  final n = int.tryParse(s('note', '0')) ?? 0;
  for (var i = 0; i < n; i++) {
    canvas.drawLine(
      Offset(20, 128 + i * 10.0),
      Offset(64, 128 + i * 10.0),
      line..strokeWidth = 1.2,
    );
  }
  line.strokeWidth = 2.2;
}
