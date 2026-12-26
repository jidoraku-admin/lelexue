import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../../content/experiment_models.dart';
import '../lab_art/lab_art.dart';

/// 查错题的装置图。坐标与数据里热点的 rect 同一套 0–1 相对坐标，
/// 所以点击区与画面对齐。已知题目用专门的图；没有专图的题目按热点 rect 画出示意块，保证每题都有图。
class SpotFigurePainter extends CustomPainter {
  SpotFigurePainter(this.experiment);
  final SpotErrorExperiment experiment;

  /// 已有专门装置图的查错题 id。
  static const Set<String> dedicated = {'U4-X4-1-a'};

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(16)),
      Paint()..color = const Color(0xFFEFF5FF),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, s.height * .94, s.width, s.height * .06),
      Paint()..color = const Color(0xFFD9C3A0),
    );
    if (experiment.id == 'U4-X4-1-a') {
      _filtration(canvas, s);
    } else {
      _generic(canvas, s);
    }
  }

  Offset _o(Size s, double x, double y) => Offset(x * s.width, y * s.height);

  Paint _st(double w, [Color c = labInk]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _p(Color c) => Paint()..color = c;

  /// 过滤装置（U4-X4-1-a）：液面高于滤纸边缘、玻璃棒没有靠在三层滤纸一侧、漏斗管口没靠烧杯内壁，
  /// 滤纸本身贴紧漏斗（这一处是对的）。
  void _filtration(Canvas c, Size s) {
    final sw = s.width * .008 + 1.5;
    // 铁架台：立柱、底座、铁圈
    c.drawLine(_o(s, .86, .08), _o(s, .86, .93), _st(sw * 2.2, labMetal));
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          s.width * .66,
          s.height * .92,
          s.width * .99,
          s.height * .96,
        ),
        const Radius.circular(4),
      ),
      _p(labMetal),
    );
    c.drawLine(_o(s, .86, .46), _o(s, .45, .46), _st(sw * 1.8, labMetal));
    c.drawOval(
      Rect.fromCenter(
        center: _o(s, .34, .46),
        width: s.width * .3,
        height: s.height * .05,
      ),
      _st(sw * 1.4, labMetal),
    );
    c.drawCircle(_o(s, .86, .46), sw * 2.2, _p(labInk));

    // 烧杯（在漏斗下方，内有少量滤液）
    final bk = Rect.fromLTRB(
      s.width * .16,
      s.height * .60,
      s.width * .60,
      s.height * .94,
    );
    final bkPath = Path()
      ..moveTo(bk.left, bk.top)
      ..lineTo(bk.left + 4, bk.bottom - 8)
      ..quadraticBezierTo(bk.left + 6, bk.bottom, bk.left + 16, bk.bottom)
      ..lineTo(bk.right - 16, bk.bottom)
      ..quadraticBezierTo(bk.right - 6, bk.bottom, bk.right - 4, bk.bottom - 8)
      ..lineTo(bk.right, bk.top);
    c.drawPath(bkPath, _p(labGlass));
    c.save();
    c.clipPath(bkPath);
    c.drawRect(
      Rect.fromLTRB(bk.left, bk.bottom - bk.height * .16, bk.right, bk.bottom),
      _p(labWater.withValues(alpha: .8)),
    );
    c.restore();
    c.drawPath(bkPath, _st(sw));

    // 漏斗：玻璃锥 + 管口（管口停在烧杯中间，没有靠壁）
    final cx = .34;
    final cone = Path()
      ..moveTo(s.width * .12, s.height * .22)
      ..lineTo(s.width * (cx - .025), s.height * .56)
      ..lineTo(s.width * (cx - .025), s.height * .70)
      ..lineTo(s.width * (cx + .025), s.height * .70)
      ..lineTo(s.width * (cx + .025), s.height * .56)
      ..lineTo(s.width * .56, s.height * .22)
      ..close();
    c.drawPath(cone, _p(labGlass));
    // 液体：液面高于滤纸边缘
    c.save();
    c.clipPath(cone);
    c.drawRect(
      Rect.fromLTRB(0, s.height * .27, s.width, s.height * .70),
      _p(const Color(0xFFB9C9A8).withValues(alpha: .85)),
    );
    c.restore();
    c.drawLine(
      _o(s, .15, .27),
      _o(s, .53, .27),
      _st(sw * .8, const Color(0xFF7A8F68)),
    );
    // 滤纸：紧贴漏斗内壁（对的）
    final paper = Path()
      ..moveTo(s.width * .145, s.height * .30)
      ..lineTo(s.width * cx, s.height * .56)
      ..lineTo(s.width * .535, s.height * .30)
      ..close();
    c.drawPath(paper, _p(const Color(0xFFFDF6E3).withValues(alpha: .75)));
    c.drawPath(paper, _st(sw * .8, const Color(0xFFB59B6A)));
    c.drawPath(cone, _st(sw));
    // 滤液滴
    c.drawCircle(_o(s, cx, .76), sw * 1.6, _p(labWater));

    // 玻璃棒：悬在漏斗外侧，没有靠在三层滤纸一边
    c.drawLine(
      _o(s, .62, .06),
      _o(s, .68, .40),
      _st(sw * 2.4, const Color(0xFFBFD3EA)),
    );
    c.drawLine(_o(s, .62, .06), _o(s, .68, .40), _st(sw * .8));
  }

  /// 没有专图的题：按热点 rect 画出带名字的示意块，点击区仍与方块对齐。
  void _generic(Canvas c, Size s) {
    for (final h in experiment.hotspots) {
      final r = h.rect;
      if (r == null) continue;
      final rect = Rect.fromLTWH(
        r.x * s.width,
        r.y * s.height,
        r.w * s.width,
        r.h * s.height,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(10)),
        _p(const Color(0xFFDDE6F7)),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: h.label,
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: labInk,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: rect.width - 8);
      tp.paint(c, rect.center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(SpotFigurePainter old) => old.experiment != experiment;
}
