// 学习屏只读望远镜演示（PH-IN-39 R0）：选物镜、目镜焦距，看镜筒长度与放大倍数。不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// 望远镜放大倍数 ≈ 物镜焦距 / 目镜焦距。
double telescopeMagnification(int objectiveCm, int eyepieceCm) =>
    objectiveCm / eyepieceCm;

/// 镜筒长度 ≈ 两镜焦距之和。
int telescopeTubeCm(int objectiveCm, int eyepieceCm) =>
    objectiveCm + eyepieceCm;

String telescopeReadout(int objectiveCm, int eyepieceCm) {
  final m = telescopeMagnification(objectiveCm, eyepieceCm);
  final tube = telescopeTubeCm(objectiveCm, eyepieceCm);
  return '镜筒约 $tube cm，放大约 ${m.toStringAsFixed(0)} 倍：'
      '物镜焦距越长、目镜焦距越短，看得越大';
}

class LearnTelescopeSim extends StatefulWidget {
  const LearnTelescopeSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnTelescopeSim> createState() => _LearnTelescopeSimState();
}

class _LearnTelescopeSimState extends State<LearnTelescopeSim> {
  static const _objectives = [20, 40, 60];
  static const _eyepieces = [2, 4, 5];
  int _obj = 40;
  int _eye = 4;

  Widget _chips(
    String key,
    String name,
    List<int> values,
    int cur,
    ValueChanged<int> on,
  ) => Wrap(
    spacing: 6,
    children: [
      for (final v in values)
        ChoiceChip(
          key: Key('$key-$v'),
          label: Text('$name $v cm'),
          selected: cur == v,
          onSelected: (_) => setState(() => on(v)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        _chips('obj', '物镜', _objectives, _obj, (v) => _obj = v),
        _chips('eye', '目镜', _eyepieces, _eye, (v) => _eye = v),
        SizedBox(
          key: const Key('telescope-canvas'),
          height: 80,
          width: double.infinity,
          child: CustomPaint(painter: _TubePainter(_obj, _eye)),
        ),
        Text(
          key: const Key('telescope-readout'),
          telescopeReadout(_obj, _eye),
        ),
      ],
    );
  }
}

class _TubePainter extends CustomPainter {
  _TubePainter(this.obj, this.eye);
  final int obj;
  final int eye;

  @override
  void paint(Canvas canvas, Size size) {
    final len = size.width * 0.9 * telescopeTubeCm(obj, eye) / 65;
    final mid = size.height / 2;
    final p = Paint()
      ..color = const Color(0xFF3B7DD8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Rect.fromLTWH(8, mid - 14, len, 28), p);
    final lens = Paint()
      ..color = const Color(0xFFE6A100)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(8, mid - 20), Offset(8, mid + 20), lens);
    canvas.drawLine(Offset(8 + len, mid - 10), Offset(8 + len, mid + 10), lens);
  }

  @override
  bool shouldRepaint(_TubePainter o) => o.obj != obj || o.eye != eye;
}
