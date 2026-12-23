// 学习屏只读回声演示（PH-IN-39 R0）：选障碍物距离，看回声多久回来；不判星、不记进度。
import 'package:material_ui/material_ui.dart';

/// 声速取 340 m/s；回声往返路程为距离的两倍。
const double kEchoSpeed = 340;

/// 人耳分辨回声的最小间隔（秒）。
const double kEchoMinGap = 0.1;

/// 回声返回所需时间（秒）。
double echoDelay(double distanceM) => 2 * distanceM / kEchoSpeed;

/// 回声与原声能否被分开听到。
bool echoAudible(double distanceM) => echoDelay(distanceM) >= kEchoMinGap;

const List<double> kEchoDistances = [5, 10, 17, 34, 68];

class LearnEchoSim extends StatefulWidget {
  const LearnEchoSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnEchoSim> createState() => _LearnEchoSimState();
}

class _LearnEchoSimState extends State<LearnEchoSim> {
  int _i = -1;

  @override
  Widget build(BuildContext context) {
    final String label;
    if (_i < 0) {
      label = '点一个距离，看回声多久回来';
    } else {
      final d = kEchoDistances[_i];
      final t = echoDelay(d).toStringAsFixed(2);
      final tail = echoAudible(d) ? '能听到单独的回声' : '间隔不足 0.1 秒，回声和原声混在一起';
      label = '${d.toStringAsFixed(0)} 米：回声 $t 秒后回来，$tail';
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var k = 0; k < kEchoDistances.length; k++)
              ChoiceChip(
                key: Key('echo-sim-d-$k'),
                label: Text('${kEchoDistances[k].toStringAsFixed(0)} 米'),
                selected: k == _i,
                onSelected: (_) => setState(() => _i = k),
              ),
          ],
        ),
        Text(key: const Key('echo-sim-readout'), label),
      ],
    );
  }
}
