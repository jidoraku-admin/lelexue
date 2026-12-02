// 第二章第 2 节「声音的特性」观测关页面：先预测，再调节频率档位对照示意波形。
import 'package:material_ui/material_ui.dart';

import 'ch02_pitch_observation.dart';

class Ch02PitchObservationPage extends StatefulWidget {
  const Ch02PitchObservationPage({super.key});

  @override
  State<Ch02PitchObservationPage> createState() =>
      _Ch02PitchObservationPageState();
}

class _Ch02PitchObservationPageState extends State<Ch02PitchObservationPage> {
  PitchPrediction? _prediction;
  int _level = kPitchLevelMin;
  bool _touched = false;
  bool _compared = false;

  bool get _predicted => _prediction != null;

  void _predict(PitchPrediction p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _setLevel(double v) {
    setState(() {
      _level = v.round();
      _touched = true;
    });
  }

  void _compare() {
    if (!_touched || _compared) return;
    setState(() => _compared = true);
  }

  static String predictionFeedback(PitchPrediction p) => isPredictionCorrect(p)
      ? '回答正确。灯灯：「先想一想，再看结果，这样记得更牢。」'
      : '灯灯：「别急，调一调频率，看看波形有什么变化。」';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('第二章 声音 · 音调（观测）')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('灯灯：把同一把钢尺伸出桌边，拨动它使其振动。如果把振动的频率调高，你预测音调会怎样？'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final p in PitchPrediction.values)
                OutlinedButton(
                  key: Key('pitch-predict-${p.name}'),
                  onPressed: _predicted ? null : () => _predict(p),
                  child: Text(p.label),
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text('你的预测：${_prediction!.label}。'),
            const SizedBox(height: 4),
            Text(predictionFeedback(_prediction!)),
          ],
          if (_predicted) ...[
            const SizedBox(height: 24),
            const Text('现在调节频率档位，观察波形的疏密。'),
            Slider(
              key: const Key('pitch-slider'),
              min: kPitchLevelMin.toDouble(),
              max: kPitchLevelMax.toDouble(),
              divisions: kPitchLevelMax - kPitchLevelMin,
              value: _level.toDouble(),
              label: '第 $_level 档',
              onChanged: _compared ? null : _setLevel,
            ),
            Text('频率档位：第 $_level 档（同一时间内振动 ${cyclesForLevel(_level)} 次，示意）'),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('pitch-wave'),
                painter: _WavePainter(
                  wavePoints(cycles: cyclesForLevel(_level)),
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('pitch-compare'),
              onPressed: (_touched && !_compared) ? _compare : null,
              child: const Text('对照预测'),
            ),
            if (_compared) ...[
              const SizedBox(height: 12),
              Text(observationConclusion(_prediction!)),
            ],
          ],
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.points, {required this.color});

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final axis = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), axis);

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = mid - points[i] * (size.height / 2 - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.points != points || old.color != color;
}
