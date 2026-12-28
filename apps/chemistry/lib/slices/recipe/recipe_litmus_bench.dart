import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的石蕊纸花与二氧化碳台面（第六单元课题2，课本实验 6-5：三朵用石蕊染成紫色的干燥纸花，
/// 第一朵喷水，第二朵干着放进装满二氧化碳的集气瓶，第三朵喷水后放进去；再取出第三朵，小心用吹风机吹干）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - w1：0 / 1（第一朵喷了水）；w3：0 / 1（第三朵喷了水）
/// - jar：none / f2 / f3（哪朵花在集气瓶里）；c3：purple / red（第三朵的颜色）
/// - dry：0 / 1（第三朵取出后用吹风机吹干了）；note：0 / 1 / 2（实验记录写了几条）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect litmusF1Zone = Rect.fromLTWH(20, 26, 60, 78);
const Rect litmusF2Zone = Rect.fromLTWH(84, 26, 60, 78);
const Rect litmusF3Zone = Rect.fromLTWH(148, 26, 60, 78);
const Rect litmusJarZone = Rect.fromLTWH(222, 54, 84, 120);
const Rect litmusDryZone = Rect.fromLTWH(20, 118, 110, 56);
const Rect litmusNoteZone = Rect.fromLTWH(136, 118, 78, 56);

/// 石蕊纸花台面各位置的热区；不认识的位置返回 null。
Rect? litmusZoneRect(String id) => switch (id) {
  'lf1' => litmusF1Zone,
  'lf2' => litmusF2Zone,
  'lf3' => litmusF3Zone,
  'ljar' => litmusJarZone,
  'ldry' => litmusDryZone,
  'lnote' => litmusNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _purple = Color(0xFF8B5CC8);
const _red = Color(0xFFE05A5A);

void paintLitmusScene(Canvas canvas, Map<String, String> st) {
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

  void flower(Offset c, Color color, {bool wet = false}) {
    canvas.drawLine(c, c + const Offset(0, 30), line..strokeWidth = 1.8);
    line.strokeWidth = 2.2;
    for (var i = 0; i < 5; i++) {
      final a = i * 1.2566;
      final p = c + Offset.fromDirection(a - 1.57, 9);
      canvas.drawCircle(p, 7.5, Paint()..color = color.withValues(alpha: 0.85));
    }
    canvas.drawCircle(c, 4, Paint()..color = const Color(0xFFF3EBB8));
    if (wet) {
      for (final d in const [Offset(-12, -6), Offset(10, -10), Offset(2, 14)]) {
        canvas.drawCircle(c + d, 2.2, Paint()..color = const Color(0xFF5BA8DC));
      }
    }
  }

  final jar = s('jar', 'none');
  final c3 = s('c3', 'purple') == 'red' ? _red : _purple;

  // 三朵纸花（不在瓶里时放在桌面上方的托盘位置）
  text('第一朵', const Offset(32, 12), 9);
  text('第二朵', const Offset(96, 12), 9);
  text('第三朵', const Offset(160, 12), 9);
  flower(const Offset(50, 60), _purple, wet: s('w1', '0') == '1');
  if (jar != 'f2') flower(const Offset(114, 60), _purple);
  if (jar != 'f3') {
    flower(
      const Offset(178, 60),
      c3,
      wet: s('w3', '0') == '1' && s('dry', '0') != '1',
    );
  }

  // 集气瓶（装满二氧化碳）
  const jarRect = Rect.fromLTWH(236, 64, 56, 108);
  canvas.drawRect(jarRect, Paint()..color = _glass.withValues(alpha: 0.28));
  canvas.drawRect(jarRect, line);
  canvas.drawRect(
    const Rect.fromLTWH(232, 60, 64, 6),
    Paint()..color = const Color(0xFFB9B2A4),
  );
  text('CO₂', const Offset(252, 150), 10);
  if (jar == 'f2') flower(const Offset(264, 100), _purple);
  if (jar == 'f3') {
    flower(const Offset(264, 100), c3, wet: s('w3', '0') == '1');
  }

  // 吹风机（吹干后出现）
  if (s('dry', '0') == '1') {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 140, 44, 18),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFE3E7EA),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 140, 44, 18),
        const Radius.circular(6),
      ),
      line..strokeWidth = 1.6,
    );
    line.strokeWidth = 2.2;
    canvas.drawLine(const Offset(46, 158), const Offset(42, 172), line);
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(78, 144 + i * 6.0),
        Offset(96, 144 + i * 6.0),
        line..strokeWidth = 1.2,
      );
    }
    line.strokeWidth = 2.2;
    text('吹干', const Offset(100, 150), 9);
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(142, 124, 74, 44),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line..strokeWidth = 1.6);
  line.strokeWidth = 2.2;
  text('实验记录', const Offset(148, 126), 9);
  final n = int.tryParse(s('note', '0')) ?? 0;
  if (n >= 1) text('只有第三朵变红', const Offset(148, 142), 8.5);
  if (n >= 2) text('碳酸使石蕊变红', const Offset(148, 154), 8.5);
}
