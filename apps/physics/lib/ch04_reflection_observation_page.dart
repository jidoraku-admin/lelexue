// 第四章「光的反射」观测关页面：先预测关系与度数，调节入射角至少 2 档后对照。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'core/catalog.dart';
import 'physics_settlement.dart';

import 'ch04_reflection_observation.dart';

class Ch04ReflectionObservationPage extends StatefulWidget {
  const Ch04ReflectionObservationPage({
    super.key,
    required this.data,
    this.embedded = false,
  });

  final ReflectionData data;

  /// 学习屏只读嵌入：不带 Scaffold，本页无进度回调（PH-IN-39 R0）。
  final bool embedded;

  @override
  State<Ch04ReflectionObservationPage> createState() =>
      _Ch04ReflectionObservationPageState();
}

class _Ch04ReflectionObservationPageState
    extends State<Ch04ReflectionObservationPage> {
  AngleRelation? _relation;
  int? _degree;
  int? _angle; // 已「量一量」得到读数的入射角
  int? _aim; // 滑块当前对准的入射角
  final Set<int> _tried = {};
  bool _compared = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final firstAngle = d.angles.first;
    final body = ListView(
        padding: const EdgeInsets.all(16),
        shrinkWrap: widget.embedded,
        physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
        children: [
          Text(d.text('obsIntro')),
          // 示意图放在最上面：下面点选角度时，图一直在屏幕里。
          // 先画镜面、法线和入射光线；选了角度、调到角度后才画反射光线，不替学生答出预测。
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('refl-diagram'),
              painter: _MirrorPainter(
                _aim ?? _angle ?? firstAngle,
                (_angle != null && _angle == (_aim ?? _angle))
                    ? d.readingFor(_angle!).reflected
                    : null,
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          if (_angle != null) ...[
            Text(
              d.text('protractor', {
                'incident': d.readingFor(_angle!).incident,
                'reflected': d.readingFor(_angle!).reflected,
              }),
            ),
          ],
          Wrap(
            spacing: 8,
            children: [
              for (final r in AngleRelation.values)
                LxButton.secondary(
                  key: Key('refl-rel-${r.name}'),
                  onPressed: _relation != null
                      ? null
                      : () => setState(() => _relation = r),
                  label: d.relationLabel(r),
                  expand: false,
                ),
            ],
          ),
          if (_relation != null) ...[
            Text(
              d.text('predictedAsk', {
                'relation': d.relationLabel(_relation!),
                'angle': firstAngle,
              }),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final a in d.angles)
                  LxButton.secondary(
                    key: Key('refl-deg-$a'),
                    onPressed: _degree != null
                        ? null
                        : () => setState(() => _degree = a),
                    label: d.text('degLabel', {'deg': a}),
                    expand: false,
                  ),
              ],
            ),
          ],
          if (_degree != null) ...[
            const SizedBox(height: 12),
            Text(d.text('adjustHint')),
            Slider(
              key: const Key('refl-slider'),
              min: 0,
              max: (d.angles.length - 1).toDouble(),
              divisions: d.angles.length - 1,
              value: (d.angles.indexOf(_aim ?? d.angles.first)).toDouble(),
              label: d.text('degLabel', {'deg': _aim ?? d.angles.first}),
              onChanged: _compared
                  ? null
                  : (v) => setState(() => _aim = d.angles[v.round()]),
            ),
            Text(
              d.text('aimNow', {'deg': _aim ?? d.angles.first}),
              key: const Key('refl-aim'),
            ),
            LxButton.secondary(
              key: const Key('refl-measure'),
              expand: false,
              onPressed: _compared
                  ? null
                  : () => setState(() {
                      _angle = _aim ?? d.angles.first;
                      _tried.add(_angle!);
                    }),
              label: d.text('measure'),
            ),
            LxButton.primary(
              key: const Key('refl-compare'),
              onPressed: canCompare(_tried) && !_compared
                  ? () => setState(() => _compared = true)
                  : null,
              label: d.text('compare'),
            ),
          ],
          if (_compared) ...[
            Text(reflectionConclusion(_relation!, d)),
            Text(
              isDegreeCorrect(_degree!, d.readingFor(firstAngle))
                  ? d.text('degCorrect')
                  : d.text('degWrong'),
            ),
            if (!widget.embedded)
              PhysicsSettlement(
                key: const Key('refl-settlement'),
                results: [
                  isRelationCorrect(_relation!, d),
                  isDegreeCorrect(_degree!, d.readingFor(firstAngle)),
                ],
                learned: [
                  SettlementLearnedItem(
                    title: PhysicsCatalog.current.unit(4).lessons[1].title,
                    explanation: reflectionConclusion(_relation!, d),
                  ),
                ],
                onNext: () => Navigator.of(context).maybePop(),
                onReplay: () => setState(() {
                  _relation = null;
                  _degree = null;
                  _angle = null;
                  _aim = null;
                  _tried.clear();
                  _compared = false;
                }),
                onBackToLesson: () => Navigator.of(context).maybePop(),
              ),
          ],
        ],
      );
    if (widget.embedded) return body;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('obsTitle', {
        'title': PhysicsCatalog.current.unit(4).lessons[1].title,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_reflection_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: body,
    );
  }
}

class _MirrorPainter extends CustomPainter {
  _MirrorPainter(this.incident, this.reflected, this.color);

  final int incident;
  final int? reflected;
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
    if (reflected != null) canvas.drawLine(o, ray(reflected!, 1), p);
  }

  @override
  bool shouldRepaint(_MirrorPainter old) =>
      old.incident != incident || old.reflected != reflected;
}
