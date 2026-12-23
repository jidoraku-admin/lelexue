// 学习屏只读振动演示（PH-IN-39 R0）：拖滑杆改变振幅，看鼓面米粒弹起的高度与响度；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

class LearnVibrationSim extends StatefulWidget {
  const LearnVibrationSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnVibrationSim> createState() => _LearnVibrationSimState();
}

class _LearnVibrationSimState extends State<LearnVibrationSim> {
  double _amp = 0;

  @override
  Widget build(BuildContext context) {
    final a = _amp.round();
    final label = a == 0
        ? '鼓面静止：没有振动，听不到声音'
        : (a < 50 ? '轻轻敲：振幅小，响度小' : '用力敲：振幅大，响度大');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        SizedBox(
          height: 90,
          width: 120,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 10 + a * 0.6,
                child: Container(
                  key: const Key('vib-sim-grain'),
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFBC02D),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Container(height: 10, width: 120, color: const Color(0xFF8D6E63)),
            ],
          ),
        ),
        Slider(
          key: const Key('vib-sim-amp'),
          min: 0,
          max: 100,
          divisions: 20,
          value: _amp,
          onChanged: (x) => setState(() => _amp = x),
        ),
        Text(key: const Key('vib-sim-readout'), label),
      ],
    );
  }
}
