// 第四章「平面镜成像」观测关页面：先预测像的位置，调节物距至少 2 档后对照。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'core/catalog.dart';

import 'ch04_mirror_image_observation.dart';

class Ch04MirrorImageObservationPage extends StatefulWidget {
  const Ch04MirrorImageObservationPage({
    super.key,
    required this.data,
    this.onCompared,
    this.embedded = false,
    this.showSettlement = true,
  });

  /// 系列页里只做对照，结算由系列页统一出一次，这里传 false，避免重复上报。
  final bool showSettlement;

  final MirrorData data;

  /// 对照后回调预测是否正确。
  final ValueChanged<bool>? onCompared;

  /// 学习屏只读嵌入：不带 Scaffold，不回调。
  final bool embedded;

  @override
  State<Ch04MirrorImageObservationPage> createState() =>
      _Ch04MirrorImageObservationPageState();
}

class _Ch04MirrorImageObservationPageState
    extends State<Ch04MirrorImageObservationPage> {
  int? _guess;
  int? _distance;
  final Set<int> _tried = {};
  bool _compared = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final first = d.readingFor(d.distances.first);
    final list = ListView(
      shrinkWrap: widget.embedded,
      physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      children: _children(d, first),
    );
    if (widget.embedded) return list;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('obsTitle', {
        'title': PhysicsCatalog.current.unit(4).lessons[2].title,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_mirror_image_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: list,
    );
  }

  List<Widget> _children(MirrorData d, MirrorReading first) {
    return [
      Text(d.text('obsIntro', {'object': first.object})),
      // 示意图放在最上面：下面点选距离时，图一直在屏幕里。
      // 先画平面镜和物体；选了距离、看过读数后才画像，不替学生答出预测。
      SizedBox(
        height: 80,
        width: double.infinity,
        child: CustomPaint(
          key: const Key('mirror-diagram'),
          painter: MirrorImagePainter(
            _distance == null ? first.object : d.readingFor(_distance!).object,
            _distance == null ? null : d.readingFor(_distance!).image,
            d.distances.last,
            Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
      if (_distance != null) ...[
        Text(
          d.text('readingTemplate', {
            'object': d.readingFor(_distance!).object,
            'image': d.readingFor(_distance!).image,
          }),
        ),
      ],
      Wrap(
        spacing: 8,
        children: [
          for (final (i, a) in d.distances.indexed)
            LxButton.secondary(
              key: Key('mirror-guess-$a'),
              onPressed: _guess != null
                  ? null
                  : () => setState(() => _guess = a),
              label: d.text('optionLabel', {
                'letter': String.fromCharCode(65 + i),
                'cm': a,
              }),
              expand: false,
            ),
        ],
      ),
      if (_guess != null) ...[
        const SizedBox(height: 12),
        Text(d.text('moveHint')),
        Wrap(
          spacing: 8,
          children: [
            for (final a in d.distances)
              ChoiceChip(
                key: Key('mirror-set-$a'),
                label: Text(d.text('cmLabel', {'cm': a})),
                selected: _distance == a,
                onSelected: _compared
                    ? null
                    : (_) => setState(() {
                        _distance = a;
                        _tried.add(a);
                      }),
              ),
          ],
        ),
        LxButton.primary(
          key: const Key('mirror-compare'),
          onPressed: canCompare(_tried) && !_compared
              ? () {
                  setState(() => _compared = true);
                  if (!widget.embedded) {
                    widget.onCompared?.call(
                      isImagePredictionCorrect(_guess!, first),
                    );
                  }
                }
              : null,
          label: d.text('compare'),
        ),
      ],
      if (_compared)
        Text(mirrorConclusion(isImagePredictionCorrect(_guess!, first), d)),
      if (_compared && !widget.embedded && widget.showSettlement)
        PhysicsSettlement(
          key: const Key('mirror-settlement'),
          results: [isImagePredictionCorrect(_guess!, first)],
          learned: [
            SettlementLearnedItem(
              title: PhysicsCatalog.current.unit(4).lessons[2].title,
              explanation: mirrorConclusion(
                isImagePredictionCorrect(_guess!, first),
                d,
              ),
            ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onReplay: () => setState(() {
            _guess = null;
            _distance = null;
            _tried.clear();
            _compared = false;
          }),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
    ];
  }
}

class MirrorImagePainter extends CustomPainter {
  MirrorImagePainter(this.object, this.image, this.maxDist, this.color);

  final int object;
  final int? image;
  final int maxDist;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final unit = (size.width / 2 - 16) / maxDist;
    final y = size.height / 2;
    final p = Paint()
      ..color = color
      ..strokeWidth = 3;
    canvas.drawLine(Offset(mid, 4), Offset(mid, size.height - 4), p);
    // 蜡烛（实心）与像（空心，同样大小）：一眼看出像与物等大（PH-IN-179）。
    const bodyW = 12.0;
    const bodyH = 26.0;
    final fill = Paint()..color = color;
    final hollow = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    void candle(double cx, Paint paint) {
      canvas.drawRect(
        Rect.fromLTWH(cx - bodyW / 2, y - bodyH / 2 + 6, bodyW, bodyH - 6),
        paint,
      );
      canvas.drawCircle(Offset(cx, y - bodyH / 2 + 1), 4, paint);
    }

    final ox = mid - object * unit;
    candle(ox, fill);
    // 虚像：空心蜡烛，与物到镜面等距，连线垂直于镜面
    if (image != null) {
      final ix = mid + image! * unit;
      canvas.drawLine(
        Offset(ox, y + bodyH / 2 + 6),
        Offset(ix, y + bodyH / 2 + 6),
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      candle(ix, hollow);
    }
  }

  @override
  bool shouldRepaint(MirrorImagePainter old) =>
      old.object != object || old.image != image;
}
