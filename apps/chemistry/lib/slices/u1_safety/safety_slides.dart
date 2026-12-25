import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../lab_art/lab_art.dart';

/// 第一单元「实验安全」讲解的逐张幻灯数据与示意画。
/// 内容依人教版九年级上册第一单元课题 2（药品取用、酒精灯与加热、实验后整理）自写概括，
/// 不含课本原文；一律写成「只在老师指导下」，不鼓励在家做实验。

class SafetySlide {
  const SafetySlide({
    required this.id,
    required this.title,
    required this.rule,
    required this.why,
    required this.quiz,
    required this.quizOk,
  });

  /// 同时决定用哪张示意画。
  final String id;
  final String title;

  /// 一句话规则（先做什么、不做什么）。
  final String rule;

  /// 为什么这样做。
  final String why;

  /// 结尾小测里的判断句。
  final String quiz;

  /// 判断句是否为「应该这样做」。
  final bool quizOk;
}

const List<SafetySlide> safetySlides = [
  SafetySlide(
    id: 'teacher',
    title: '先记住：老师在场才做实验',
    rule: '实验只在实验室、在老师指导下进行；先听清要求再动手，不在家自己做。',
    why: '药品和仪器用错会受伤，老师能马上帮你处理。',
    quiz: '老师还没讲完要求，就先动手把药品混在一起试试。',
    quizOk: false,
  ),
  SafetySlide(
    id: 'lamp_lit',
    title: '酒精灯：禁止对点',
    rule: '点燃酒精灯要用火柴；绝不能用燃着的酒精灯去点另一盏。',
    why: '倾斜的灯里酒精会洒出，容易着火。',
    quiz: '用燃着的酒精灯去点燃另一盏酒精灯。',
    quizOk: false,
  ),
  SafetySlide(
    id: 'lamp_cap',
    title: '酒精灯：灯帽盖灭，不用嘴吹',
    rule: '用完用灯帽盖灭，再轻提一下灯帽放走热气；不能用嘴吹。',
    why: '嘴吹会让火焰窜进灯里，盖灭最安全。',
    quiz: '实验结束，用灯帽把酒精灯盖灭。',
    quizOk: true,
  ),
  SafetySlide(
    id: 'tube',
    title: '加热试管：三分之一，口不对人',
    rule: '液体不超过试管容积的三分之一；试管口斜向上，不对着自己和别人；先预热再集中加热。',
    why: '液体太多、管口对人，热液喷出就会伤人。',
    quiz: '给试管加热时，让管口对着同学，方便他看现象。',
    quizOk: false,
  ),
  SafetySlide(
    id: 'beaker',
    title: '加热烧杯：垫陶土网',
    rule: '烧杯加热要放在铁圈的陶土网上，液体不超过容积的一半。',
    why: '烧杯底大，直接烧会受热不均而炸裂。',
    quiz: '加热烧杯时，先在铁圈上垫好陶土网。',
    quizOk: true,
  ),
  SafetySlide(
    id: 'taste',
    title: '不尝药品，不用手直接拿',
    rule: '不尝任何药品的味道，不用手直接接触药品；取用要用药匙或镊子，并按老师要求的量。',
    why: '很多药品有腐蚀性或毒性，闻起来、看起来无害也不行。',
    quiz: '觉得白色粉末像糖，尝一小口试试。',
    quizOk: false,
  ),
  SafetySlide(
    id: 'waft',
    title: '闻气味：用手轻轻扇动',
    rule: '不把鼻孔凑到容器口；用手在瓶口上方轻轻扇动，让极少量气体飘过来。',
    why: '气体可能刺激呼吸道，扇闻只吸入很少一点。',
    quiz: '闻气味时，用手在瓶口轻轻扇动，让少量气体飘过来。',
    quizOk: true,
  ),
  SafetySlide(
    id: 'wash',
    title: '实验后：洗净仪器，洗手',
    rule: '实验完毕，药品按老师要求处理，仪器洗净放好，最后用肥皂洗手。',
    why: '手上可能沾到药品，洗手能避免带进嘴里。',
    quiz: '实验结束后，整理好仪器并洗净双手。',
    quizOk: true,
  ),
];

/// 一张幻灯的示意画（4:3 画布，坐标随画布缩放）。
class SafetyScenePainter extends CustomPainter {
  SafetyScenePainter(this.id);
  final String id;

  static const _skin = Color(0xFFFFD9B0);
  static const _coat = Color(0xFFFFFFFF);
  static const _blue = Color(0xFF5B8DEF);

  @override
  void paint(Canvas canvas, Size s) {
    final bg = Paint()..color = const Color(0xFFEFF5FF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(20)),
      bg,
    );
    // 桌面
    canvas.drawRect(
      Rect.fromLTWH(0, s.height * .84, s.width, s.height * .16),
      Paint()..color = const Color(0xFFD9C3A0),
    );
    switch (id) {
      case 'teacher':
        _teacher(canvas, s);
      case 'lamp_lit':
        _lampLit(canvas, s);
      case 'lamp_cap':
        _lampCap(canvas, s);
      case 'tube':
        _tube(canvas, s);
      case 'beaker':
        _beaker(canvas, s);
      case 'taste':
        _taste(canvas, s);
      case 'waft':
        _waft(canvas, s);
      case 'wash':
        _wash(canvas, s);
    }
  }

  Paint _p(Color c) => Paint()..color = c;
  Paint _st(double w, [Color c = labInk]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  void _divider(Canvas c, Size s) {
    final p = _st(2, const Color(0xFFB8C4DD));
    for (var y = s.height * .06; y < s.height * .8; y += 14) {
      c.drawLine(Offset(s.width / 2, y), Offset(s.width / 2, y + 7), p);
    }
  }

  void _person(Canvas c, Offset head, double r, {bool coat = false}) {
    // 身体
    final body = Path()
      ..moveTo(head.dx - r * 1.5, head.dy + r * 4.2)
      ..quadraticBezierTo(
        head.dx - r * 1.4,
        head.dy + r * 1.1,
        head.dx,
        head.dy + r * 1.0,
      )
      ..quadraticBezierTo(
        head.dx + r * 1.4,
        head.dy + r * 1.1,
        head.dx + r * 1.5,
        head.dy + r * 4.2,
      )
      ..close();
    c.drawPath(body, _p(coat ? _coat : _blue));
    c.drawPath(body, _st(r * .08));
    paintFace(c, head, r);
    // 护目镜
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: head + Offset(0, -r * .1),
          width: r * 1.6,
          height: r * .45,
        ),
        Radius.circular(r * .2),
      ),
      _st(r * .09, const Color(0xFF3B6FD8)),
    );
  }

  void _teacher(Canvas c, Size s) {
    _person(c, Offset(s.width * .2, s.height * .3), s.width * .09, coat: true);
    _person(c, Offset(s.width * .8, s.height * .4), s.width * .075);
    final table = Rect.fromLTWH(
      s.width * .33,
      s.height * .7,
      s.width * .34,
      s.height * .06,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(table, const Radius.circular(6)),
      _p(const Color(0xFFB98F5C)),
    );
    paintInstrument(
      c,
      LabInstrument.beaker,
      Rect.fromLTWH(
        s.width * .36,
        s.height * .46,
        s.width * .12,
        s.height * .24,
      ),
      liquid: labWater,
      fill: .4,
    );
    paintInstrument(
      c,
      LabInstrument.tube,
      Rect.fromLTWH(
        s.width * .53,
        s.height * .43,
        s.width * .05,
        s.height * .27,
      ),
      liquid: labWater,
      fill: .3,
    );
    paintMark(c, Offset(s.width * .5, s.height * .2), s.width * .045, ok: true);
  }

  void _lampLit(Canvas c, Size s) {
    _divider(c, s);
    final h = s.height * .3;
    // 左：对点（错）：手持燃着的灯倾斜，去碰桌上另一盏的灯芯
    final a = Rect.fromLTWH(s.width * .11, s.height * .52, h * .8, h);
    paintInstrument(c, LabInstrument.lamp, a);
    final pivot = Offset(s.width * .42, s.height * .72);
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(-.9);
    paintInstrument(
      c,
      LabInstrument.lamp,
      Rect.fromLTWH(-h * .4, -h, h * .8, h),
      flame: true,
    );
    c.restore();
    paintMark(
      c,
      Offset(s.width * .25, s.height * .12),
      s.width * .05,
      ok: false,
    );
    // 右：用火柴（对）
    final b = Rect.fromLTWH(s.width * .62, s.height * .52, h * .8, h);
    paintInstrument(c, LabInstrument.lamp, b);
    final wick = Offset(b.center.dx, b.top + h * .27);
    final tail = wick + Offset(s.width * .16, -s.height * .22);
    c.drawLine(
      tail,
      wick + const Offset(4, -2),
      _st(5, const Color(0xFFB98F5C)),
    );
    c.drawCircle(wick + const Offset(4, -3), 7, _p(const Color(0xFFD64545)));
    final f = Path()
      ..moveTo(wick.dx + 2, wick.dy - 8)
      ..quadraticBezierTo(wick.dx - 8, wick.dy - 20, wick.dx + 2, wick.dy - 34)
      ..quadraticBezierTo(wick.dx + 12, wick.dy - 20, wick.dx + 2, wick.dy - 8);
    c.drawPath(f, _p(labFlame));
    paintMark(
      c,
      Offset(s.width * .75, s.height * .12),
      s.width * .05,
      ok: true,
    );
  }

  void _lampCap(Canvas c, Size s) {
    _divider(c, s);
    final h = s.height * .34;
    // 左：嘴吹（错）
    final a = Rect.fromLTWH(s.width * .3, s.height * .5, h * .8, h);
    paintInstrument(c, LabInstrument.lamp, a, flame: true);
    paintFace(
      c,
      Offset(s.width * .1, s.height * .4),
      s.width * .075,
      mouthOpen: true,
      look: 3,
    );
    for (var i = 0; i < 3; i++) {
      final y = s.height * (.38 + i * .05);
      c.drawLine(
        Offset(s.width * .19, y),
        Offset(s.width * .26, y),
        _st(3, labMetal),
      );
    }
    paintMark(
      c,
      Offset(s.width * .25, s.height * .12),
      s.width * .05,
      ok: false,
    );
    // 右：灯帽（对）
    final b = Rect.fromLTWH(s.width * .64, s.height * .5, h * .8, h);
    paintInstrument(c, LabInstrument.lamp, b);
    final capR = Rect.fromCenter(
      center: Offset(b.center.dx, s.height * .33),
      width: h * .55,
      height: h * .5,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(capR, const Radius.circular(10)),
      _p(const Color(0xFFA0AEC8)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(capR, const Radius.circular(10)),
      _st(2.5),
    );
    c.drawLine(
      Offset(b.center.dx, capR.bottom + 4),
      Offset(b.center.dx, b.top - 4),
      _st(3, labGood),
    );
    c.drawPath(
      Path()
        ..moveTo(b.center.dx - 8, b.top - 12)
        ..lineTo(b.center.dx, b.top - 2)
        ..lineTo(b.center.dx + 8, b.top - 12),
      _st(3, labGood),
    );
    paintMark(
      c,
      Offset(s.width * .75, s.height * .12),
      s.width * .05,
      ok: true,
    );
  }

  void _tubeAt(
    Canvas c,
    Offset pivot,
    double h,
    double angle, {
    double fill = .33,
    bool marks = false,
  }) {
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(angle);
    final r = Rect.fromCenter(center: Offset.zero, width: h * .26, height: h);
    paintInstrument(c, LabInstrument.tube, r, liquid: labWater, fill: fill);
    // 试管夹
    c.drawRect(
      Rect.fromLTWH(r.left - 3, r.top + h * .26, r.width + 6, 7),
      _p(const Color(0xFF6B5B3A)),
    );
    if (marks) {
      final y = r.bottom - h * .26;
      c.drawLine(
        Offset(r.left - 5, y),
        Offset(r.right + 5, y),
        _st(1.5, labGood),
      );
    }
    c.restore();
  }

  void _tube(Canvas c, Size s) {
    _divider(c, s);
    final h = s.height * .5;
    // 左：管口对人（错）
    _tubeAt(c, Offset(s.width * .27, s.height * .55), h, math.pi / 4, fill: .7);
    paintInstrument(
      c,
      LabInstrument.lamp,
      Rect.fromLTWH(s.width * .1, s.height * .6, s.width * .12, s.height * .24),
      flame: true,
    );
    paintFace(c, Offset(s.width * .43, s.height * .22), s.width * .06);
    final red = _st(3, labBad);
    c.drawLine(
      Offset(s.width * .34, s.height * .36),
      Offset(s.width * .4, s.height * .29),
      red,
    );
    paintMark(
      c,
      Offset(s.width * .25, s.height * .1),
      s.width * .05,
      ok: false,
    );
    // 右：三分之一、口朝空处（对）
    _tubeAt(
      c,
      Offset(s.width * .77, s.height * .55),
      h,
      -math.pi / 4,
      fill: .33,
      marks: true,
    );
    paintInstrument(
      c,
      LabInstrument.lamp,
      Rect.fromLTWH(
        s.width * .84,
        s.height * .62,
        s.width * .12,
        s.height * .24,
      ),
      flame: true,
    );
    paintFace(c, Offset(s.width * .92, s.height * .26), s.width * .05, look: 3);
    c.drawLine(
      Offset(s.width * .66, s.height * .36),
      Offset(s.width * .6, s.height * .27),
      _st(3, labGood),
    );
    paintMark(c, Offset(s.width * .75, s.height * .1), s.width * .05, ok: true);
  }

  void _beaker(Canvas c, Size s) {
    final stand = Rect.fromLTWH(
      s.width * .2,
      s.height * .08,
      s.width * .6,
      s.height * .8,
    );
    paintInstrument(c, LabInstrument.stand, stand);
    final sr = labFit(stand, labAspect[LabInstrument.stand]!);
    final ringY = sr.top + sr.height * .38;
    final ringCx = sr.left + sr.width * .68;
    final ringW = sr.width * .64;
    // 陶土网
    final mesh = Rect.fromCenter(
      center: Offset(ringCx, ringY),
      width: ringW,
      height: sr.height * .1,
    );
    c.drawOval(mesh, _p(const Color(0x88A0AEC8)));
    for (var i = -3; i <= 3; i++) {
      c.drawLine(
        Offset(ringCx + i * ringW * .13, ringY - sr.height * .045),
        Offset(ringCx + i * ringW * .13, ringY + sr.height * .045),
        _st(1, labMetal),
      );
    }
    c.drawOval(mesh, _st(2.5, labMetal));
    final bh = sr.height * .34;
    paintInstrument(
      c,
      LabInstrument.beaker,
      Rect.fromCenter(
        center: Offset(ringCx, ringY - bh / 2 - 2),
        width: bh,
        height: bh,
      ),
      liquid: labWater,
      fill: .4,
    );
    final lh = sr.height * .24;
    paintInstrument(
      c,
      LabInstrument.lamp,
      Rect.fromLTWH(ringCx - lh * .4, ringY + sr.height * .2, lh * .8, lh),
      flame: true,
    );
    paintMark(
      c,
      Offset(s.width * .88, s.height * .14),
      s.width * .05,
      ok: true,
    );
  }

  void _taste(Canvas c, Size s) {
    _divider(c, s);
    // 左：尝（错）
    paintFace(
      c,
      Offset(s.width * .2, s.height * .42),
      s.width * .1,
      mouthOpen: true,
    );
    paintInstrument(
      c,
      LabInstrument.dropperBottle,
      Rect.fromLTWH(s.width * .33, s.height * .5, s.width * .12, s.height * .3),
      liquid: const Color(0xFFF3C969),
    );
    c.drawLine(
      Offset(s.width * .34, s.height * .55),
      Offset(s.width * .27, s.height * .5),
      _st(3, labBad),
    );
    paintMark(
      c,
      Offset(s.width * .25, s.height * .1),
      s.width * .05,
      ok: false,
    );
    // 右：药匙取用，远远看（对）
    paintInstrument(
      c,
      LabInstrument.gasJar,
      Rect.fromLTWH(
        s.width * .6,
        s.height * .46,
        s.width * .14,
        s.height * .36,
      ),
      liquid: const Color(0xFFF5F5F0),
      fill: .45,
    );
    final spoon = Path()
      ..moveTo(s.width * .66, s.height * .26)
      ..lineTo(s.width * .67, s.height * .54);
    c.drawPath(spoon, _st(4, labMetal));
    c.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * .67, s.height * .56),
        width: 18,
        height: 12,
      ),
      _p(labMetal),
    );
    c.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * .67, s.height * .545),
        width: 11,
        height: 6,
      ),
      _p(const Color(0xFFF5F5F0)),
    );
    paintFace(c, Offset(s.width * .88, s.height * .4), s.width * .07, look: -2);
    paintMark(c, Offset(s.width * .75, s.height * .1), s.width * .05, ok: true);
  }

  void _waft(Canvas c, Size s) {
    _divider(c, s);
    // 左：鼻子凑到管口（错）
    paintInstrument(
      c,
      LabInstrument.tube,
      Rect.fromLTWH(s.width * .3, s.height * .25, s.width * .06, s.height * .5),
      liquid: labWater,
      fill: .3,
    );
    paintFace(c, Offset(s.width * .2, s.height * .26), s.width * .08, look: 4);
    paintMark(
      c,
      Offset(s.width * .25, s.height * .08),
      s.width * .05,
      ok: false,
    );
    // 右：用手扇（对）
    paintInstrument(
      c,
      LabInstrument.gasJar,
      Rect.fromLTWH(s.width * .6, s.height * .5, s.width * .14, s.height * .32),
      liquid: labWater,
      fill: .3,
    );
    final hand = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(s.width * .67, s.height * .36),
        width: s.width * .12,
        height: s.height * .07,
      ),
      const Radius.circular(10),
    );
    c.drawRRect(hand, _p(_skin));
    c.drawRRect(hand, _st(2));
    for (var i = 0; i < 3; i++) {
      final x = s.width * (.64 + i * .03);
      c.drawLine(
        Offset(x, s.height * .325),
        Offset(x - 4, s.height * .27),
        _st(3, _skin),
      );
    }
    for (var i = 0; i < 2; i++) {
      final y = s.height * (.42 + i * .06);
      final w = Path()
        ..moveTo(s.width * .74, y)
        ..quadraticBezierTo(s.width * .78, y - 10, s.width * .82, y)
        ..quadraticBezierTo(s.width * .86, y + 10, s.width * .88, y);
      c.drawPath(w, _st(2.5, labMetal));
    }
    paintFace(c, Offset(s.width * .91, s.height * .3), s.width * .06, look: -3);
    paintMark(
      c,
      Offset(s.width * .75, s.height * .08),
      s.width * .05,
      ok: true,
    );
  }

  void _wash(Canvas c, Size s) {
    // 水池
    final basin = Rect.fromLTWH(
      s.width * .2,
      s.height * .62,
      s.width * .6,
      s.height * .24,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(basin, const Radius.circular(18)),
      _p(const Color(0xFFD7DEEC)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(basin, const Radius.circular(18)),
      _st(3),
    );
    // 水龙头
    final tap = Path()
      ..moveTo(s.width * .5, s.height * .62)
      ..lineTo(s.width * .5, s.height * .18)
      ..quadraticBezierTo(
        s.width * .5,
        s.height * .1,
        s.width * .4,
        s.height * .1,
      )
      ..lineTo(s.width * .34, s.height * .1);
    c.drawPath(tap, _st(10, labMetal));
    c.drawLine(
      Offset(s.width * .34, s.height * .13),
      Offset(s.width * .34, s.height * .5),
      _st(5, labWater),
    );
    // 双手
    for (final dx in [-1.0, 1.0]) {
      final hand = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(s.width * .34 + dx * s.width * .06, s.height * .5),
          width: s.width * .12,
          height: s.height * .1,
        ),
        const Radius.circular(18),
      );
      c.drawRRect(hand, _p(_skin));
      c.drawRRect(hand, _st(2));
    }
    // 泡泡
    final bub = _st(2, const Color(0xFF7FB6E8));
    for (final b in [
      const Offset(.24, .4),
      const Offset(.28, .33),
      const Offset(.44, .38),
      const Offset(.42, .46),
      const Offset(.22, .5),
    ]) {
      c.drawCircle(
        Offset(s.width * b.dx, s.height * b.dy),
        s.width * (.012 + (b.dx * 7 % 1) * .015),
        bub,
      );
    }
    // 洗净的仪器
    paintInstrument(
      c,
      LabInstrument.beaker,
      Rect.fromLTWH(s.width * .66, s.height * .4, s.width * .11, s.height * .2),
    );
    paintInstrument(
      c,
      LabInstrument.tube,
      Rect.fromLTWH(
        s.width * .8,
        s.height * .38,
        s.width * .04,
        s.height * .26,
      ),
    );
    paintMark(
      c,
      Offset(s.width * .85, s.height * .14),
      s.width * .05,
      ok: true,
    );
  }

  @override
  bool shouldRepaint(SafetyScenePainter old) => old.id != id;
}
