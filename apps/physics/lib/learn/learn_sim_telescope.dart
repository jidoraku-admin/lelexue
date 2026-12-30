// 学习屏只读望远镜演示（PH-IN-39 R0）：选物镜、目镜焦距，调节两镜距离把像调清楚。不判星、不记进度。
// 不显示放大倍数：课本第 131 页只见「放大倍率」字样，公式待核（见 docs/source-texts/physics-g8a-ch03-06-page-index.md）。
import 'package:material_ui/material_ui.dart';

/// 像是否调清楚：目镜位置滑到合适处才清楚。只给「清楚 / 还不清楚」，不写任何数值。
/// 合适位置由所选两镜的焦距决定（间距与焦距的关系课本记录未见原文，待核，不对学生显示）。
bool telescopeInFocus(int objectiveCm, int eyepieceCm, int gapCm) =>
    (gapCm - (objectiveCm + eyepieceCm)).abs() <= 2;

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
  double _gap = 30; // 目镜位置（滑块），不向学生显示数值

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
        Row(
          children: [
            const Text('前后移动目镜'),
            Expanded(
              child: Slider(
                key: const Key('telescope-gap'),
                value: _gap,
                min: 10,
                max: 70,
                semanticFormatterCallback: (_) => '目镜位置',
                onChanged: (v) => setState(() => _gap = v),
              ),
            ),
          ],
        ),
        SizedBox(
          key: const Key('telescope-canvas'),
          height: 80,
          width: double.infinity,
          child: CustomPaint(painter: _TubePainter(_gap)),
        ),
        Text(
          key: const Key('telescope-readout'),
          telescopeInFocus(_obj, _eye, _gap.round())
              ? '看清了：物镜先成缩小的实像，目镜再把它放大，视角变大'
              : '调节两镜距离，直到看清',
        ),
      ],
    );
  }
}

class _TubePainter extends CustomPainter {
  _TubePainter(this.gap);
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final len = size.width * 0.9 * gap / 75;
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
  bool shouldRepaint(_TubePainter o) => o.gap != gap;
}
