// 第四章「光的反射」观测关页面：先预测关系与度数，调节入射角至少 2 档后对照。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'ch04_reflection_observation.dart';

class Ch04ReflectionObservationPage extends StatefulWidget {
  const Ch04ReflectionObservationPage({super.key, required this.data});

  final ReflectionData data;

  @override
  State<Ch04ReflectionObservationPage> createState() =>
      _Ch04ReflectionObservationPageState();
}

class _Ch04ReflectionObservationPageState
    extends State<Ch04ReflectionObservationPage> {
  AngleRelation? _relation;
  int? _degree;
  int? _angle;
  final Set<int> _tried = {};
  bool _compared = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final firstAngle = d.angles.first;
    return Scaffold(
      appBar: AppBar(
        title: Text('${PhysicsCatalog.current.unit(4).title} · ${PhysicsCatalog.current.unit(4).lessons[1].title}（观测）'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('灯灯：激光笔射向平面镜，图中灰线是法线。先预测，提交后不可更改。（情境为界面模拟）'),
          Wrap(
            spacing: 8,
            children: [
              for (final r in AngleRelation.values)
                OutlinedButton(
                  key: Key('refl-rel-${r.name}'),
                  onPressed: _relation != null
                      ? null
                      : () => setState(() => _relation = r),
                  child: Text(r.label),
                ),
            ],
          ),
          if (_relation != null) ...[
            Text('你的预测：${_relation!.label}。入射角为 $firstAngle° 时，反射角是多少？'),
            Wrap(
              spacing: 8,
              children: [
                for (final a in d.angles)
                  OutlinedButton(
                    key: Key('refl-deg-$a'),
                    onPressed: _degree != null
                        ? null
                        : () => setState(() => _degree = a),
                    child: Text('$a°'),
                  ),
              ],
            ),
          ],
          if (_degree != null) ...[
            const SizedBox(height: 12),
            const Text('调节入射角（至少试 2 档）：'),
            Wrap(
              spacing: 8,
              children: [
                for (final a in d.angles)
                  ChoiceChip(
                    key: Key('refl-set-$a'),
                    label: Text('$a°'),
                    selected: _angle == a,
                    onSelected: _compared
                        ? null
                        : (_) => setState(() {
                            _angle = a;
                            _tried.add(a);
                          }),
                  ),
              ],
            ),
            if (_angle != null) ...[
              SizedBox(
                height: 140,
                width: double.infinity,
                child: CustomPaint(
                  key: const Key('refl-diagram'),
                  painter: _MirrorPainter(
                    _angle!,
                    d.readingFor(_angle!).reflected,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              Text(
                '量角器：入射角 ${d.readingFor(_angle!).incident}°，'
                '反射角 ${d.readingFor(_angle!).reflected}°',
              ),
            ],
            ElevatedButton(
              key: const Key('refl-compare'),
              onPressed: canCompare(_tried) && !_compared
                  ? () => setState(() => _compared = true)
                  : null,
              child: const Text('对照预测'),
            ),
          ],
          if (_compared) ...[
            Text(reflectionConclusion(_relation!, d)),
            Text(
              isDegreeCorrect(_degree!, d.readingFor(firstAngle))
                  ? '度数预测正确。'
                  : '度数预测与读数不一致，可再挑战，不扣经验。',
            ),
          ],
        ],
      ),
    );
  }
}

class _MirrorPainter extends CustomPainter {
  _MirrorPainter(this.incident, this.reflected, this.color);

  final int incident;
  final int reflected;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final o = Offset(size.width / 2, size.height - 4);
    final len = size.height - 8;
    Offset ray(int deg, int sign) {
      final r = deg * math.pi / 180;
      return Offset(o.dx + sign * len * math.sin(r), o.dy - len * math.cos(r));
    }

    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, o.dy), Offset(size.width, o.dy), p);
    canvas.drawLine(
      o,
      Offset(o.dx, o.dy - len),
      Paint()
        ..color = const Color(0xFF666666)
        ..strokeWidth = 1,
    );
    canvas.drawLine(o, ray(incident, -1), p);
    canvas.drawLine(o, ray(reflected, 1), p);
  }

  @override
  bool shouldRepaint(_MirrorPainter old) =>
      old.incident != incident || old.reflected != reflected;
}
