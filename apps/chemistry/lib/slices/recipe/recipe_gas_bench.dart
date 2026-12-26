import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 「闯·实验配方」的气体制取台面（装置按课本画：铁架台、试管、导管、水槽、集气瓶）。
/// 台面状态是一组字符串键值，和 [recipeBenchSize] 的坐标系一致：
/// - tube：empty / drug（装了药品）/ cotton（管口有棉花）
/// - stopper：1 塞着带导管的塞子，0 塞子连导管先拿在一旁
/// - fixed：1 已固定在铁架台上、管口略向下
/// - lamp：capped / lit / out；heat：none / pre / focus
/// - pipe：out（导管口在水面上）/ water（在水里）/ jar（伸到集气瓶口下）
/// - bubbles：none / check（气密性）/ air（刚冒出的是空气）/ steady（连续均匀）
/// - jar：none（空瓶在桌上）/ filled（装满水盖着玻璃片）/ water（倒扣在水槽里）/
///   gas（正在收集）/ capped（水下盖好）/ table（正放在桌上）
/// - test：none / relight（带火星的木条伸进正放在桌上的集气瓶，复燃）
/// 只用 CustomPaint 静态画，柔和色，不闪烁（0043）。

const Rect gasStandZone = Rect.fromLTWH(4, 46, 26, 128);
const Rect gasTubeZone = Rect.fromLTWH(34, 98, 92, 40);
const Rect gasLampZone = Rect.fromLTWH(22, 142, 52, 34);
const Rect gasTroughZone = Rect.fromLTWH(178, 148, 124, 28);
const Rect gasJarZone = Rect.fromLTWH(212, 96, 48, 52);
const Rect gasTableZone = Rect.fromLTWH(126, 138, 56, 38);

/// 气体台面各位置的热区；不认识的位置返回 null。
Rect? gasZoneRect(String id) => switch (id) {
  'gstand' => gasStandZone,
  'gtube' => gasTubeZone,
  'glamp' => gasLampZone,
  'gtrough' => gasTroughZone,
  'gjar' => gasJarZone,
  'gtable' => gasTableZone,
  _ => null,
};

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);
const _water = Color(0x66A5D8F0);

const Offset _tubeBottom = Offset(44, 118);
const Offset _tubeMouth = Offset(112, 132);
const double _troughWaterY = 148;
const double _jarX = 218;
const double _jarW = 36;
const double _jarTop = 100;
const double _jarMouthY = 156;

void paintGasScene(Canvas canvas, Map<String, String> st) {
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

  // 铁架台
  final wood = Paint()..color = const Color(0xFFC9A66B);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(4, 172, 48, 6),
      const Radius.circular(3),
    ),
    wood,
  );
  canvas.drawRect(const Rect.fromLTWH(14, 46, 5, 128), Paint()..color = _ink);
  final fixed = s('fixed', '0') == '1';
  if (fixed) {
    canvas.drawLine(
      const Offset(17, 104),
      const Offset(70, 124),
      Paint()
        ..color = const Color(0xFF9C6B3F)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  // 酒精灯
  final lamp = s('lamp', 'capped');
  const cx = 48.0;
  final body = Path()
    ..moveTo(cx - 16, 176)
    ..quadraticBezierTo(cx - 19, 160, cx - 8, 154)
    ..lineTo(cx + 8, 154)
    ..quadraticBezierTo(cx + 19, 160, cx + 16, 176)
    ..close();
  canvas.drawPath(body, Paint()..color = const Color(0xFFD6ECE4));
  canvas.drawPath(body, line);
  canvas.drawRect(
    const Rect.fromLTWH(cx - 2, 146, 4, 8),
    Paint()..color = const Color(0xFF8A7B66),
  );
  if (lamp == 'capped' || lamp == 'out') {
    final cap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(cx - 8, 140, 16, 16),
      const Radius.circular(6),
    );
    canvas.drawRRect(cap, Paint()..color = const Color(0xFFB8DCD0));
    canvas.drawRRect(cap, line);
  }
  if (lamp == 'lit') {
    final flame = Path()
      ..moveTo(cx, 146)
      ..cubicTo(cx - 12, 138, cx - 8, 126, cx, 120)
      ..cubicTo(cx + 8, 126, cx + 12, 138, cx, 146)
      ..close();
    canvas.drawPath(flame, Paint()..color = const Color(0xCCF6A03C));
    canvas.drawCircle(
      const Offset(cx, 140),
      3,
      Paint()..color = const Color(0xFFFFF2B0),
    );
  }

  // 试管（口略向下时按 fixed 画斜；没固定时平放在架子前）
  final b = fixed ? _tubeBottom : const Offset(44, 124);
  final m = fixed ? _tubeMouth : const Offset(112, 124);
  final dir = (m - b);
  final len = dir.distance;
  final ang = dir.direction;
  canvas.save();
  canvas.translate(b.dx, b.dy);
  canvas.rotate(ang);
  const w = 14.0;
  final tubePath = Path()
    ..moveTo(len, -w / 2)
    ..lineTo(w / 2, -w / 2)
    ..arcToPoint(
      const Offset(w / 2, w / 2),
      radius: const Radius.circular(w / 2),
      clockwise: false,
    )
    ..lineTo(len, w / 2);
  final tube = s('tube', 'empty');
  if (tube != 'empty') {
    canvas.drawRect(
      Rect.fromLTRB(w / 2, -w / 2 + 1, w / 2 + 16, w / 2 - 1),
      Paint()..color = const Color(0xFF8B5FA8),
    );
    canvas.drawCircle(
      const Offset(w / 2, 0),
      w / 2 - 1,
      Paint()..color = const Color(0xFF8B5FA8),
    );
  }
  if (tube == 'cotton') {
    canvas.drawOval(
      Rect.fromLTWH(len - 22, -w / 2 + 1, 14, w - 2),
      Paint()..color = const Color(0xFFF2EFE6),
    );
  }
  canvas.drawPath(tubePath, line);
  canvas.drawLine(Offset(len, -w / 2 - 2), Offset(len, w / 2 + 2), line);
  canvas.restore();
  if (tube != 'empty') text('高锰酸钾', const Offset(34, 98));

  // 导管：塞子在管口，先向外再向上，横过水槽边，向下进水槽；
  // 塞子拿下时塞子连导管整体抬高一截，不入水。
  final stopperOn = s('stopper', '1') == '1';
  final lift = stopperOn ? 0.0 : -24.0;
  final pipeEnd = s('pipe', 'out');
  final stopperAt = _tubeMouth + Offset(0, lift);
  final route = Path()
    ..moveTo(stopperAt.dx, stopperAt.dy)
    ..lineTo(stopperAt.dx + 12, stopperAt.dy - 6)
    ..lineTo(205, 126 + lift);
  if (stopperOn) {
    switch (pipeEnd) {
      case 'water':
        route.lineTo(205, 160);
      case 'jar':
        route
          ..lineTo(205, 160)
          ..lineTo(236, 160)
          ..lineTo(236, 152);
      default:
        route.lineTo(205, 134);
    }
  } else {
    route.lineTo(205, 134 + lift);
  }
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
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: stopperAt, width: 10, height: 14),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFFB98B5E),
  );
  if (!stopperOn) text('塞子先拿下', stopperAt + const Offset(-8, -26));

  // 水槽
  final trough = RRect.fromRectAndCorners(
    const Rect.fromLTWH(178, 140, 124, 36),
    bottomLeft: const Radius.circular(6),
    bottomRight: const Radius.circular(6),
  );
  canvas.drawRect(
    const Rect.fromLTWH(180, _troughWaterY, 120, 28),
    Paint()..color = _water,
  );
  canvas.drawRRect(trough, line);
  text('水槽', const Offset(272, 160));

  // 集气瓶
  void jarUpright(double x, {bool gas = false, bool plate = false}) {
    final r = Rect.fromLTWH(x, 140, 26, 36);
    canvas.drawRect(r, Paint()..color = gas ? const Color(0x33F6D9A8) : _glass);
    canvas.drawRect(r, line);
    if (plate) {
      canvas.drawLine(Offset(x - 3, 140), Offset(x + 29, 140), line);
    }
    if (gas) text('氧气', Offset(x + 2, 150));
  }

  final jar = s('jar', 'none');
  const tableX = 138.0;
  switch (jar) {
    case 'none':
      jarUpright(tableX);
    case 'filled':
      jarUpright(tableX, plate: true);
      canvas.drawRect(
        const Rect.fromLTWH(tableX, 140, 26, 36),
        Paint()..color = _water,
      );
      text('装满水', const Offset(tableX - 2, 128));
    case 'table':
      jarUpright(tableX, gas: true, plate: true);
    case 'water' || 'gas' || 'capped':
      const r = Rect.fromLTWH(_jarX, _jarTop, _jarW, _jarMouthY - _jarTop);
      // 倒扣的集气瓶：氧气在上，把水往下排；水在下面。
      final gasBottom = switch (jar) {
        'gas' => 128.0,
        'capped' => _jarMouthY,
        _ => _jarTop,
      };
      canvas.drawRect(r, Paint()..color = _water);
      if (gasBottom > _jarTop) {
        canvas.drawRect(
          Rect.fromLTRB(_jarX, _jarTop, _jarX + _jarW, gasBottom),
          Paint()..color = const Color(0x55F6D9A8),
        );
      }
      canvas.drawRect(r, line);
      if (jar == 'capped') {
        canvas.drawLine(
          const Offset(_jarX - 3, _jarMouthY),
          const Offset(_jarX + _jarW + 3, _jarMouthY),
          line,
        );
      }
      if (jar != 'water') text('氧气', const Offset(_jarX + 6, 112));
  }

  // 检验氧气：带火星的木条伸进瓶里复燃
  if (s('test', 'none') == 'relight' && jar == 'table') {
    canvas.drawLine(
      const Offset(tableX + 44, 108),
      const Offset(tableX + 14, 156),
      Paint()
        ..color = const Color(0xFF9C6B3F)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(tableX + 14, 156),
      6,
      Paint()..color = const Color(0xCCF6A03C),
    );
    canvas.drawCircle(
      const Offset(tableX + 14, 156),
      2.6,
      Paint()..color = const Color(0xFFFFF2B0),
    );
    text('木条复燃：是氧气', const Offset(tableX - 6, 94), 9);
  } else if (jar == 'table') {
    text('收集到的氧气', const Offset(tableX - 14, 178), 9);
  }

  // 气泡
  final bubbles = s('bubbles', 'none');
  if (bubbles != 'none') {
    final at = s('pipe', 'out') == 'jar'
        ? const Offset(236, 150)
        : const Offset(205, 156);
    final n = bubbles == 'steady' ? 4 : 2;
    for (var i = 0; i < n; i++) {
      canvas.drawCircle(
        at + Offset(i.isEven ? -3.0 : 3.0, -8.0 - i * 7),
        2.2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        at + Offset(i.isEven ? -3.0 : 3.0, -8.0 - i * 7),
        2.2,
        line..strokeWidth = 1,
      );
    }
    if (bubbles == 'check') text('有气泡', const Offset(150, 146));
    if (bubbles == 'air') text('先冒出的是空气', const Offset(130, 108));
    if (bubbles == 'steady') text('连续均匀', const Offset(150, 108));
  }
  if (s('heat', 'none') == 'pre') text('来回移动', const Offset(70, 150));
  if (s('heat', 'none') == 'focus') text('集中加热', const Offset(70, 150));
}
