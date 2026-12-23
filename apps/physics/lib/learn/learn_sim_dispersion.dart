// 学习屏只读色散演示（PH-IN-39 R0）：点一种色光，看它经三棱镜后的偏折；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

const List<(String, Color)> kDispersionBands = [
  ('红', Color(0xFFE53935)),
  ('橙', Color(0xFFFB8C00)),
  ('黄', Color(0xFFFDD835)),
  ('绿', Color(0xFF43A047)),
  ('蓝', Color(0xFF1E88E5)),
  ('靛', Color(0xFF3949AB)),
  ('紫', Color(0xFF8E24AA)),
];

class LearnDispersionSim extends StatefulWidget {
  const LearnDispersionSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnDispersionSim> createState() => _LearnDispersionSimState();
}

class _LearnDispersionSimState extends State<LearnDispersionSim> {
  int _i = -1;

  @override
  Widget build(BuildContext context) {
    final String label;
    if (_i < 0) {
      label = '点一种色光，看它被棱镜偏折多少';
    } else {
      final how = _i == 0 ? '最小' : (_i == 6 ? '最大' : '居中');
      label = '${kDispersionBands[_i].$1}光：偏折$how（紫光偏折最大，红光最小）';
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        SizedBox(
          height: 90,
          width: 200,
          child: CustomPaint(
            key: const Key('disp-sim-rays'),
            painter: _RayPainter(_i),
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (var k = 0; k < kDispersionBands.length; k++)
              GestureDetector(
                key: Key('disp-sim-band-$k'),
                onTap: () => setState(() => _i = k),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kDispersionBands[k].$2,
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: k == _i ? 3 : 0,
                      color: const Color(0xFF212121),
                    ),
                  ),
                  child: Text(kDispersionBands[k].$1),
                ),
              ),
          ],
        ),
        Text(key: const Key('disp-sim-readout'), label),
      ],
    );
  }
}

class _RayPainter extends CustomPainter {
  _RayPainter(this.sel);
  final int sel;

  @override
  void paint(Canvas c, Size s) {
    final tip = Offset(s.width * 0.45, s.height * 0.5);
    final p = Paint()
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    p.color = const Color(0xFF9E9E9E);
    c.drawLine(Offset(0, s.height * 0.5), tip, p);
    for (var k = 0; k < kDispersionBands.length; k++) {
      if (sel >= 0 && sel != k) continue;
      p.color = kDispersionBands[k].$2;
      c.drawLine(tip, Offset(s.width, s.height * (0.2 + 0.1 * k)), p);
    }
  }

  @override
  bool shouldRepaint(_RayPainter o) => o.sel != sel;
}
