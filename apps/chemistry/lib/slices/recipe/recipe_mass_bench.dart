import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的质量守恒台面（第五单元课题1，课本图 5-1：铜粉平铺在锥形瓶底，
/// 瓶口塞单孔橡胶塞，玻璃导管上端系小气球；放在天平上称，再放陶土网上用酒精灯加热，冷却后再称）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - at：table（瓶放在桌面）/ scale（瓶在天平上）/ gauze（瓶在陶土网上）
/// - powder：none / red（红色铜粉）/ black（受热后变黑）
/// - stopper：0 / 1（塞紧了带导管的单孔塞）；balloon：none / small / big（气球鼓起）
/// - lamp：0 / 1（酒精灯点着）
/// - w1：0 / 1（称了加热前的总质量 m₁）；w2：0 / 1（冷却后称了 m₂）；note：0 / 1（写下结论）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。课本没写用量，台面不出现任何数字。

const Rect massFlaskZone = Rect.fromLTWH(120, 112, 80, 64);
const Rect massNeckZone = Rect.fromLTWH(134, 66, 52, 46);
const Rect massScaleZone = Rect.fromLTWH(10, 96, 104, 80);
const Rect massGauzeZone = Rect.fromLTWH(206, 80, 106, 96);
const Rect massNoteZone = Rect.fromLTWH(112, 2, 100, 42);

/// 质量守恒台面各位置的热区；不认识的位置返回 null。
Rect? massZoneRect(String id) => switch (id) {
  'mflask' => massFlaskZone,
  'mneck' => massNeckZone,
  'mscale' => massScaleZone,
  'mgauze' => massGauzeZone,
  'mnote' => massNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

void paintMassScene(Canvas canvas, Map<String, String> st) {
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
        base.dx - 8,
        base.dy - h * 0.4,
        base.dx - 4,
        base.dy - h * 0.8,
        base.dx,
        base.dy - h,
      )
      ..cubicTo(
        base.dx + 4,
        base.dy - h * 0.8,
        base.dx + 8,
        base.dy - h * 0.4,
        base.dx,
        base.dy,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xCCF6A03C));
  }

  final at = s('at', 'table');
  final w1 = s('w1', '0') == '1';
  final w2 = s('w2', '0') == '1';

  // 天平：底座、托盘、显示屏（不出现数字，只写 m₁ / m₂ 和比较结果）
  final scaleCx = 62.0;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 160, 92, 16),
      const Radius.circular(4),
    ),
    Paint()..color = const Color(0xFFE3E7EA),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 160, 92, 16),
      const Radius.circular(4),
    ),
    line..strokeWidth = 1.6,
  );
  canvas.drawLine(
    const Offset(30, 154),
    const Offset(94, 154),
    line..strokeWidth = 2.6,
  );
  line.strokeWidth = 2.2;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(26, 164, 72, 9),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFFFFF8E6),
  );
  final cmp = w1 && w2;
  final shown = cmp ? 'm₁ = m₂' : (w2 ? '称出 m₂' : (w1 ? '称出 m₁' : '天平'));
  text(shown, const Offset(36, 163), 8.5);

  // 陶土网 + 铁架 + 酒精灯
  canvas.drawLine(
    const Offset(224, 176),
    const Offset(232, 118),
    line..strokeWidth = 2,
  );
  canvas.drawLine(const Offset(296, 176), const Offset(288, 124), line);
  canvas.drawRect(
    const Rect.fromLTWH(224, 124, 72, 5),
    Paint()..color = const Color(0xFFB9B2A4),
  );
  canvas.drawRect(
    const Rect.fromLTWH(224, 124, 72, 5),
    line..strokeWidth = 1.4,
  );
  line.strokeWidth = 2.2;
  text('陶土网', const Offset(232, 134), 8.5);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(246, 150, 28, 26),
      const Radius.circular(5),
    ),
    Paint()..color = _glass.withValues(alpha: 0.55),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(246, 150, 28, 26),
      const Radius.circular(5),
    ),
    line..strokeWidth = 1.6,
  );
  line.strokeWidth = 2.2;
  if (s('lamp', '0') == '1') flame(const Offset(260, 148), 22);

  // 锥形瓶的位置
  final (double cx, double bottom) = switch (at) {
    'scale' => (scaleCx, 152.0),
    'gauze' => (260.0, 122.0),
    _ => (160.0, 176.0),
  };
  final top = bottom - 66;
  final flask = Path()
    ..moveTo(cx - 8, top)
    ..lineTo(cx - 8, top + 20)
    ..lineTo(cx - 30, bottom)
    ..lineTo(cx + 30, bottom)
    ..lineTo(cx + 8, top + 20)
    ..lineTo(cx + 8, top);
  canvas.drawPath(flask, Paint()..color = _glass.withValues(alpha: 0.3));

  final powder = s('powder', 'none');
  if (powder != 'none') {
    final c = powder == 'black'
        ? const Color(0xFF3A3A3A)
        : const Color(0xFFB5603C);
    final p = Path()
      ..moveTo(cx - 25, bottom - 8)
      ..lineTo(cx - 30, bottom)
      ..lineTo(cx + 30, bottom)
      ..lineTo(cx + 25, bottom - 8)
      ..close();
    canvas.drawPath(p, Paint()..color = c);
  }
  canvas.drawPath(flask, line);

  if (s('stopper', '0') == '1') {
    final plug = Path()
      ..moveTo(cx - 10, top - 7)
      ..lineTo(cx + 10, top - 7)
      ..lineTo(cx + 7, top + 3)
      ..lineTo(cx - 7, top + 3)
      ..close();
    canvas.drawPath(plug, Paint()..color = const Color(0xFFC9814F));
    canvas.drawPath(plug, line..strokeWidth = 1.6);
    line.strokeWidth = 2.2;
    // 玻璃导管 + 小气球
    canvas.drawLine(Offset(cx, top - 7), Offset(cx, top - 20), line);
    final b = s('balloon', 'none');
    if (b != 'none') {
      final r = b == 'big' ? 15.0 : 7.0;
      final c = Offset(cx, top - 20 - r);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * 1.7, height: r * 2),
        Paint()..color = const Color(0xBBF08CA0),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * 1.7, height: r * 2),
        line..strokeWidth = 1.4,
      );
      line.strokeWidth = 2.2;
    }
  }

  // 现象小标签（放在瓶子旁边，不压住别的东西）
  final labelX = at == 'gauze' ? cx - 100 : cx + 34;
  if (s('powder', 'none') == 'black') {
    text('红色铜粉变黑', Offset(labelX, bottom - 22), 8.5);
  }
  if (s('balloon', 'none') == 'big') {
    text('气球鼓起', Offset(labelX, top - 12), 8.5);
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(120, 6, 86, 34),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line..strokeWidth = 1.6);
  line.strokeWidth = 2.2;
  text('实验记录', const Offset(126, 8), 9);
  if (s('note', '0') == '1') {
    text('反应前后总质量不变', const Offset(124, 22), 9);
  }
}
