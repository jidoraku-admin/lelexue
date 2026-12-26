import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的电解水台面（水电解器：中间注水管、左右各一支带活塞的玻璃管、两个电极，右边直流电源）。
/// 台面状态（字符串键值，坐标系同 [recipeBenchSize]）：
/// - water：empty / full（水注满）；additive：0 / 1（加了少量氢氧化钠，增强导电性）
/// - wire：0 / 1（电极接到直流电源上）；power：off / on
/// - gas：none / grow（两极都有气泡）/ ratio（两管气体体积 2∶1）
/// - testPos：none / relight（带火星木条复燃）；testNeg：none / burn（点燃，淡蓝色火焰）
/// - note：0 / 1（记录好现象和结论）
/// 左边的管接负极，右边的管接正极。只用 CustomPaint 静态画（0043）。

const Rect waterTankZone = Rect.fromLTWH(108, 66, 104, 92);
const Rect waterNegZone = Rect.fromLTWH(108, 10, 40, 56);
const Rect waterPosZone = Rect.fromLTWH(172, 10, 40, 56);
const Rect waterPowerZone = Rect.fromLTWH(228, 108, 84, 66);
const Rect waterNoteZone = Rect.fromLTWH(8, 96, 80, 76);

/// 电解水台面各位置的热区；不认识的位置返回 null。
Rect? waterZoneRect(String id) => switch (id) {
  'wtank' => waterTankZone,
  'wneg' => waterNegZone,
  'wpos' => waterPosZone,
  'wpower' => waterPowerZone,
  'wnote' => waterNoteZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _water = Color(0x66A5D8F0);

const double _negX = 118;
const double _posX = 182;
const double _tubeW = 20;
const double _tubeTop = 40;
const double _tubeBottom = 142;
const double _waterTop = 46;

void paintWaterScene(Canvas canvas, Map<String, String> st) {
  String s(String k, String d) => st[k] ?? d;
  final line = Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void text(String t, Offset at, [double size = 10, Color? color]) {
    TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: color ?? _ink,
            fontSize: size,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, at);
  }

  final full = s('water', 'empty') == 'full';
  final gas = s('gas', 'none');
  // 气体把水排开：负极管里的气体是正极管的 2 倍。
  final negGas = switch (gas) {
    'grow' => 14.0,
    'ratio' => 56.0,
    _ => 0.0,
  };
  final posGas = switch (gas) {
    'grow' => 8.0,
    'ratio' => 28.0,
    _ => 0.0,
  };

  // 底座
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(104, 168, 116, 8),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFFC9A66B),
  );

  // 中间的注水管（顶上开口，下面通向两支管）
  const midX = 150.0;
  const midW = 24.0;
  final mid = Rect.fromLTWH(midX, 22, midW, 124);
  if (full) {
    canvas.drawRect(
      Rect.fromLTWH(midX, _waterTop, midW, 100),
      Paint()..color = _water,
    );
  }
  canvas.drawRect(mid, line);
  text('注水口', const Offset(142, 8), 9);

  // 底部连通管
  canvas.drawRect(
    const Rect.fromLTWH(_negX, 142, _posX - _negX + _tubeW, 14),
    Paint()..color = full ? _water : _glass.withValues(alpha: 0.5),
  );
  canvas.drawRect(
    const Rect.fromLTWH(_negX, 142, _posX - _negX + _tubeW, 14),
    line,
  );

  void tube(double x, double gasH) {
    final r = Rect.fromLTWH(x, _tubeTop, _tubeW, _tubeBottom - _tubeTop);
    canvas.drawRect(r, Paint()..color = _glass.withValues(alpha: 0.35));
    if (full) {
      canvas.drawRect(
        Rect.fromLTRB(x, _waterTop + gasH, x + _tubeW, _tubeBottom),
        Paint()..color = _water,
      );
      if (gasH > 0) {
        canvas.drawRect(
          Rect.fromLTWH(x, _waterTop, _tubeW, gasH),
          Paint()..color = const Color(0x44F6E3B0),
        );
      }
    }
    canvas.drawRect(r, line);
    // 活塞
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 3, _tubeTop - 8, _tubeW - 6, 8),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFB98B5E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 3, _tubeTop - 8, _tubeW - 6, 8),
        const Radius.circular(2),
      ),
      line..strokeWidth = 1.4,
    );
    line.strokeWidth = 2.2;
    // 电极
    canvas.drawLine(
      Offset(x + _tubeW / 2, 112),
      Offset(x + _tubeW / 2, _tubeBottom + 2),
      Paint()
        ..color = const Color(0xFF6C7A84)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  tube(_negX, negGas);
  tube(_posX, posGas);
  // 电极上常驻的正负号
  text('－', const Offset(_negX + _tubeW / 2 - 4, 124), 14);
  text('＋', const Offset(_posX + _tubeW / 2 - 6, 124), 14);
  text('负极 －', const Offset(_negX - 10, 158), 9);
  text('正极 ＋', const Offset(_posX + 2, 158), 9);

  // 通电后两极的气泡
  if (s('power', 'off') == 'on' && full) {
    void bubbles(double x, int n) {
      for (var i = 0; i < n; i++) {
        final c = Offset(x + _tubeW / 2 + (i.isEven ? -4 : 4), 106 - i * 10);
        canvas.drawCircle(c, 2.2, Paint()..color = Colors.white);
        canvas.drawCircle(c, 2.2, line..strokeWidth = 1);
      }
      line.strokeWidth = 2.2;
    }

    bubbles(_negX, 4);
    bubbles(_posX, 2);
  }
  if (gas == 'ratio') {
    text('氢气', const Offset(_negX + 1, _waterTop + 8), 9);
    text('氧气', const Offset(_posX + 1, _waterTop - 1), 9);
    text('体积约 2∶1', const Offset(8, 56), 9);
    // 刻度：负极管 4 格，正极管 2 格
    for (var i = 1; i <= 4; i++) {
      final y = _waterTop + i * 14.0;
      canvas.drawLine(
        Offset(_negX - 5, y),
        Offset(_negX, y),
        line..strokeWidth = 1.2,
      );
      if (i <= 2) {
        canvas.drawLine(
          Offset(_posX - 5, y),
          Offset(_posX, y),
          line..strokeWidth = 1.2,
        );
      }
    }
    line.strokeWidth = 2.2;
    text('4格', const Offset(_negX - 24, _waterTop + 46), 9);
    text('2格', const Offset(_posX + _tubeW + 3, _waterTop + 18), 9);
  }
  if (s('additive', '0') == '1') {
    text('加了少量氢氧化钠', const Offset(8, 84), 9);
  }

  // 直流电源与导线
  final box = RRect.fromRectAndRadius(
    const Rect.fromLTWH(244, 120, 56, 44),
    const Radius.circular(6),
  );
  canvas.drawRRect(box, Paint()..color = const Color(0xFFE6EDF2));
  canvas.drawRRect(box, line);
  text('直流电源', const Offset(250, 124), 9);
  text('－', const Offset(250, 142), 12);
  text('＋', const Offset(282, 142), 12);
  final on = s('power', 'off') == 'on';
  canvas.drawCircle(
    const Offset(272, 156),
    3,
    Paint()..color = on ? const Color(0xFF6FBF73) : const Color(0xFFB0BCC4),
  );
  if (s('wire', '0') == '1') {
    final wire = Paint()
      ..color = const Color(0xFFD9744A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(252, 164)
        ..lineTo(252, 182)
        ..lineTo(_negX + _tubeW / 2, 182)
        ..lineTo(_negX + _tubeW / 2, _tubeBottom + 2),
      wire,
    );
    canvas.drawPath(
      Path()
        ..moveTo(290, 164)
        ..lineTo(290, 186)
        ..lineTo(_posX + _tubeW / 2, 186)
        ..lineTo(_posX + _tubeW / 2, _tubeBottom + 2),
      wire,
    );
  }

  // 木条检验
  if (s('testPos', 'none') == 'relight') {
    canvas.drawLine(
      const Offset(_posX + 36, 40),
      const Offset(_posX + 12, 30),
      Paint()
        ..color = const Color(0xFF9C6B3F)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(_posX + 12, 30),
      4,
      Paint()..color = const Color(0xCCF6A03C),
    );
    text('木条复燃：氧气', const Offset(_posX + 12, 14), 9);
  }
  if (s('testNeg', 'none') == 'burn') {
    final flame = Path()
      ..moveTo(_negX + 8, 34)
      ..cubicTo(_negX - 2, 28, _negX + 2, 18, _negX + 8, 14)
      ..cubicTo(_negX + 14, 18, _negX + 18, 28, _negX + 8, 34)
      ..close();
    canvas.drawPath(flame, Paint()..color = const Color(0xAA7FB8F0));
    text('淡蓝色火焰：氢气', const Offset(8, 24), 9);
  }

  // 记录本
  final note = RRect.fromRectAndRadius(
    const Rect.fromLTWH(14, 104, 60, 60),
    const Radius.circular(4),
  );
  canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF8E6));
  canvas.drawRRect(note, line);
  text('实验记录', const Offset(20, 108), 9);
  if (s('note', '0') == '1') {
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(20, 128 + i * 10.0),
        Offset(66, 128 + i * 10.0),
        line..strokeWidth = 1.2,
      );
    }
    line.strokeWidth = 2.2;
  }
}
