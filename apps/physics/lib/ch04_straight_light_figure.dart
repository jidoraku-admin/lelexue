// 第四章「光的直线传播」光路图（PH-IN-111）：光源、三块带孔挡板、光屏；
// 光沿直线前进，遇到孔不在同一直线上的挡板就被挡住，只有三孔共线时屏上才出现光斑。
import 'package:shared/widgets/lx_ui.dart' show LxTheme;
import 'package:material_ui/material_ui.dart';

import 'ch04_straight_light_observation.dart';

class StraightLightFigure extends StatelessWidget {
  const StraightLightFigure({
    super.key,
    required this.holes,
    required this.ui,
  });

  /// 三块挡板此刻的孔位档位（0–4）。光源对准第一块挡板的孔。
  final List<int> holes;
  final Map<String, dynamic> ui;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('light-figure'),
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF10223A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: CustomPaint(
        painter: _FigurePainter(
          holes,
          (ui['figureBaffle'] as String?) ?? '挡板',
          (ui['figureScreen'] as String?) ?? '光屏',
          (ui['figureLamp'] as String?) ?? '光源',
        ),
      ),
    );
  }
}

class _FigurePainter extends CustomPainter {
  _FigurePainter(this.holes, this.baffle, this.screen, this.lamp);

  final List<int> holes;
  final String baffle;
  final String screen;
  final String lamp;

  void _text(Canvas c, String s, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: LxTheme.fontFamily, color: Colors.white70, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, 0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top = 18.0, bottom = h - 22.0;
    double yOf(int level) => bottom - (bottom - top) * level / (holeLevels - 1);
    final xs = [w * 0.3, w * 0.5, w * 0.7];
    final screenX = w * 0.9;
    final lampX = w * 0.08;
    final beamY = yOf(holes[0]);
    // 挡板：竖条，孔所在处留空。
    final wall = Paint()..color = const Color(0xFF90A4AE);
    const holeH = 14.0;
    for (var i = 0; i < 3; i++) {
      final hy = yOf(holes[i]);
      canvas.drawRect(Rect.fromLTRB(xs[i] - 4, top - 10, xs[i] + 4, hy - holeH / 2), wall);
      canvas.drawRect(Rect.fromLTRB(xs[i] - 4, hy + holeH / 2, xs[i] + 4, bottom + 10), wall);
      _text(canvas, '$baffle${i + 1}', Offset(xs[i], h - 16));
    }
    // 光线：从光源出发一直向右，遇到孔不在光线高度的挡板就停下。
    var endX = screenX;
    for (var i = 0; i < 3; i++) {
      if (holes[i] != holes[0]) {
        endX = xs[i] - 4;
        break;
      }
    }
    canvas.drawLine(
      Offset(lampX, beamY),
      Offset(endX, beamY),
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..strokeWidth = 3,
    );
    canvas.drawCircle(Offset(lampX, beamY), 9, Paint()..color = const Color(0xFFFFF59D));
    _text(canvas, lamp, Offset(lampX, beamY + 12));
    // 光屏与光斑。
    canvas.drawRect(
      Rect.fromLTRB(screenX - 3, top - 10, screenX + 3, bottom + 10),
      Paint()..color = Colors.white,
    );
    _text(canvas, screen, Offset(screenX, h - 16));
    if (endX == screenX) {
      canvas.drawCircle(Offset(screenX, beamY), 8, Paint()..color = const Color(0xFFFFF59D));
    }
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.holes.join() != holes.join() ||
      old.baffle != baffle ||
      old.screen != screen ||
      old.lamp != lamp;
}
