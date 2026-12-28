import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的分子运动台面（氨水与酚酞：A 杯酚酞溶液、B 杯浓氨水，用大烧杯罩住，
/// 两杯不接触；另有取 A 杯溶液滴氨水的试管和实验记录）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - a：0 / water（A 杯有蒸馏水）/ ph（再滴了酚酞，无色）
/// - b：0 / nh3（B 杯装了浓氨水）
/// - cover：0 / 1（A、B 两杯放在一起，用大烧杯罩住）
/// - wait：0 / 1（静置了几分钟）；A 杯在 a=ph、b=nh3、cover=1、wait=1 时变红
/// - ctrl：0 / 1（从 A 杯取了少量溶液放进试管，无色）；ctrlLook：0 / 1（试管里滴了浓氨水，变红）
/// - note：0 / 1 / 2（实验记录写了几条结论）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect diffuseAZone = Rect.fromLTWH(66, 104, 56, 70);
const Rect diffuseBZone = Rect.fromLTWH(138, 104, 56, 70);
const Rect diffuseCoverZone = Rect.fromLTWH(54, 52, 160, 50);
const Rect diffuseCtrlZone = Rect.fromLTWH(232, 112, 60, 62);
const Rect diffuseNoteZone = Rect.fromLTWH(232, 24, 80, 80);

/// 分子运动台面各位置的热区；不认识的位置返回 null。
Rect? diffuseZoneRect(String id) => switch (id) {
  'dA' => diffuseAZone,
  'dB' => diffuseBZone,
  'dC' => diffuseCoverZone,
  'dK' => diffuseCtrlZone,
  'dN' => diffuseNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintDiffuseScene(Canvas canvas, Map<String, String> st) {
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

  void cup(Rect r, Color? liquid, String name) {
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.3));
    if (liquid != null) {
      canvas.drawRect(
        Rect.fromLTRB(r.left, r.top + r.height * 0.45, r.right, r.bottom),
        Paint()..color = liquid,
      );
    }
    canvas.drawRect(r, line);
    text(name, Offset(r.left + 2, r.bottom + 2), 9);
  }

  final a = s('a', '0');
  final b = s('b', '0');
  final covered = s('cover', '0') == '1';
  final waited = s('wait', '0') == '1';
  final red = a == 'ph' && b == 'nh3' && covered && waited;

  // 大烧杯（罩在 A、B 上方）
  if (covered) {
    canvas.drawRect(
      const Rect.fromLTWH(56, 70, 156, 102),
      Paint()..color = _glass.withValues(alpha: 0.18),
    );
    canvas.drawRect(const Rect.fromLTWH(56, 70, 156, 102), line);
    text('大烧杯', const Offset(150, 56), 9);
  }

  // A 杯：蒸馏水 + 酚酞（无色，变红后偏红）
  cup(
    const Rect.fromLTWH(76, 118, 34, 54),
    a == '0' ? null : (red ? const Color(0xAAE57373) : const Color(0x66DCEFFB)),
    'A 杯',
  );
  // B 杯：浓氨水（无色）
  cup(
    const Rect.fromLTWH(150, 118, 34, 54),
    b == 'nh3' ? const Color(0x66C9D6E2) : null,
    'B 杯',
  );

  // 氨分子从 B 杯飘向 A 杯（只在罩住并静置后画几个小圆点）
  if (covered && waited && b == 'nh3') {
    for (var i = 0; i < 4; i++) {
      final c = Offset(144 - i * 10.0, 106 + (i.isEven ? 0 : 6.0));
      canvas.drawCircle(c, 2.4, Paint()..color = const Color(0xFF7BA7D7));
    }
    text('氨分子运动', const Offset(96, 86), 9);
  }
  if (red) text('变红', const Offset(82, 104), 9);

  // 试管：取了少量 A 杯溶液（无色），滴入浓氨水后变红
  if (s('ctrl', '0') == '1') {
    final tube = RRect.fromRectAndCorners(
      const Rect.fromLTWH(254, 116, 18, 56),
      bottomLeft: const Radius.circular(9),
      bottomRight: const Radius.circular(9),
    );
    canvas.drawRRect(tube, Paint()..color = _glass.withValues(alpha: 0.3));
    final looked = s('ctrlLook', '0') == '1';
    canvas.save();
    canvas.clipRRect(tube);
    canvas.drawRect(
      const Rect.fromLTWH(254, 142, 18, 30),
      Paint()
        ..color = looked ? const Color(0xAAE57373) : const Color(0x66DCEFFB),
    );
    canvas.restore();
    canvas.drawRRect(tube, line);
    text('试管', const Offset(252, 174), 9);
    if (looked) text('变红', const Offset(252, 102), 9);
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(240, 30, 66, 62),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line);
  text('实验记录', const Offset(246, 34), 9);
  final n = int.tryParse(s('note', '0')) ?? 0;
  for (var i = 0; i < n; i++) {
    canvas.drawLine(
      Offset(246, 54 + i * 12.0),
      Offset(300, 54 + i * 12.0),
      line..strokeWidth = 1.2,
    );
  }
  line.strokeWidth = 2.2;
}
