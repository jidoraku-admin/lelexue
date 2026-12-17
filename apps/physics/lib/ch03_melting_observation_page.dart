// 第三章「熔化和凝固」观测关页面：先预测，再逐分钟画曲线，看完后对照。
import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'ch03_melting_observation.dart';

class Ch03MeltingObservationPage extends StatefulWidget {
  const Ch03MeltingObservationPage({
    super.key,
    required this.curve,
    this.onCompared,
  });

  final MeltCurve curve;

  /// 对照后回调预测是否正确（一次对照记 1 题）。
  final ValueChanged<bool>? onCompared;

  @override
  State<Ch03MeltingObservationPage> createState() =>
      _Ch03MeltingObservationPageState();
}

class _Ch03MeltingObservationPageState
    extends State<Ch03MeltingObservationPage> {
  MeltTrend? _prediction;
  int _minute = 0;
  bool _compared = false;

  bool get _seenAll => _minute >= widget.curve.points.last[0];

  @override
  Widget build(BuildContext context) {
    final c = widget.curve;
    return Scaffold(
      appBar: AppBar(
        title: Text('${PhysicsCatalog.current.unit(3).title} · ${PhysicsCatalog.current.unit(3).lessons[1].title}（观测）'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('灯灯：匀速加热${c.substance}，熔化过程中温度会怎样变化？（情境为界面模拟）'),
          Wrap(
            spacing: 8,
            children: [
              for (final t in MeltTrend.values)
                OutlinedButton(
                  key: Key('melt-predict-${t.name}'),
                  onPressed: _prediction != null
                      ? null
                      : () => setState(() => _prediction = t),
                  child: Text(t.label),
                ),
            ],
          ),
          if (_prediction != null) ...[
            const SizedBox(height: 12),
            Text('你的预测：${_prediction!.label}。'),
            ElevatedButton(
              key: const Key('melt-step'),
              onPressed: _seenAll || _compared
                  ? null
                  : () => setState(() => _minute++),
              child: const Text('前进 1 分钟'),
            ),
            Text(
              '第 $_minute 分钟：${c.temps[_minute]} ℃，状态：${stateLabel(c, _minute)}',
            ),
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('melt-curve'),
                painter: _CurvePainter(
                  c.temps.sublist(0, _minute + 1),
                  c.temps,
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            ElevatedButton(
              key: const Key('melt-compare'),
              onPressed: _seenAll && !_compared
                  ? () {
                      setState(() => _compared = true);
                      widget.onCompared?.call(
                        isMeltPredictionCorrect(_prediction!, c),
                      );
                    }
                  : null,
              child: const Text('对照预测'),
            ),
            if (_compared) ...[
              if (c.plateau != null) const Text('平台段：温度不变'),
              Text(meltConclusion(_prediction!, c)),
            ],
          ],
        ],
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.shown, this.all, this.color);

  final List<int> shown;
  final List<int> all;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = all.reduce((a, b) => a < b ? a : b).toDouble();
    final hi = all.reduce((a, b) => a > b ? a : b).toDouble();
    final path = Path();
    for (var i = 0; i < shown.length; i++) {
      final x = size.width * i / (all.length - 1);
      final y =
          size.height - (shown[i] - lo) / (hi - lo) * (size.height - 8) - 4;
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
  bool shouldRepaint(_CurvePainter old) => old.shown.length != shown.length;
}
