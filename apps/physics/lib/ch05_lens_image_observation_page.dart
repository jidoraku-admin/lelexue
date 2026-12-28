// 第五章「凸透镜成像的规律」观测关页面：先预测档位 A 的成像性质，调节至少 3 档后对照。
// 模拟当前用 widget 回退绘制（设计 2.2：S-12-d 未登记时回退 widget）。
import 'core/catalog.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

import 'ch05_lens_image_observation.dart';

/// 凸透镜成像模拟的资源键（决定 0023：学科只经 S-12 封装按键调用，不直接依赖 flame）。
final AnimationKey kLensSimKey = AnimationKey('physics.ch05.lens_image_sim');

/// 创建物理第五章的动画服务：只登记键；Flame 后端由共通在应用启动时传入。
DefaultAnimationService buildLensAnimationService({
  List<AnimationBackend> backends = const [],
}) {
  final service = DefaultAnimationService(backends: backends);
  service.register(kLensSimKey, AnimationKind.simulation);
  return service;
}

class Ch05LensImageObservationPage extends StatefulWidget {
  Ch05LensImageObservationPage({
    super.key,
    required this.data,
    AnimationService? animationService,
  }) : animationService = animationService ?? buildLensAnimationService();

  final LensData data;
  final AnimationService animationService;

  @override
  State<Ch05LensImageObservationPage> createState() =>
      _Ch05LensImageObservationPageState();
}

class _Ch05LensImageObservationPageState
    extends State<Ch05LensImageObservationPage> {
  LensSize? _size;
  bool? _upright;
  bool? _virtual;
  bool _submitted = false;
  String? _stage;
  final Set<String> _tried = {};
  bool _compared = false;
  AnimationHandle? _handle;

  /// 调档时：Flame 场景已登记则播放；未登记或加载失败时保持下方 widget 回退图示。
  void _playSim() {
    _handle?.dispose();
    _handle = null;
    if (MediaQuery.of(context).disableAnimations) return;
    if (widget.animationService.isAvailable(kLensSimKey)) {
      _handle = widget.animationService.create(kLensSimKey)..play();
    }
  }

  @override
  void dispose() {
    _handle?.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _size != null && _upright != null && _virtual != null && !_submitted;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final first = d.stages.first;
    final firstResult = d.resultFor(first);
    return LessonScaffold(
      subject: 'physics',
      title: d.text('title', {
        'unit': PhysicsCatalog.current.unit(5).title,
        'lesson': PhysicsCatalog.current.unit(5).lessons[2].title,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch05_lens_image_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u5',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(d.text('intro', {'object': first.object, 'focal': d.focal})),
          Text(d.text('sizeLabel')),
          Wrap(
            spacing: 8,
            children: [
              for (final s in LensSize.values)
                ChoiceChip(
                  key: Key('lens-size-${s.name}'),
                  label: Text(d.sizeLabel(s)),
                  selected: _size == s,
                  onSelected: _submitted
                      ? null
                      : (_) => setState(() => _size = s),
                ),
            ],
          ),
          Text(d.text('uprightLabel')),
          Wrap(
            spacing: 8,
            children: [
              for (final (v, t) in [
                (true, d.text('upright')),
                (false, d.text('inverted')),
              ])
                ChoiceChip(
                  key: Key('lens-upright-$v'),
                  label: Text(t),
                  selected: _upright == v,
                  onSelected: _submitted
                      ? null
                      : (_) => setState(() => _upright = v),
                ),
            ],
          ),
          Text(d.text('virtualLabel')),
          Wrap(
            spacing: 8,
            children: [
              for (final (v, t) in [
                (false, d.text('realImage')),
                (true, d.text('virtualImage')),
              ])
                ChoiceChip(
                  key: Key('lens-virtual-$v'),
                  label: Text(t),
                  selected: _virtual == v,
                  onSelected: _submitted
                      ? null
                      : (_) => setState(() => _virtual = v),
                ),
            ],
          ),
          LxButton.primary(
            key: const Key('lens-submit'),
            onPressed: _canSubmit
                ? () => setState(() => _submitted = true)
                : null,
            label: d.text('submit'),
          ),
          if (_submitted) ...[
            const SizedBox(height: 12),
            Text(d.text('moveLamp')),
            Wrap(
              spacing: 8,
              children: [
                for (final s in d.stages)
                  ChoiceChip(
                    key: Key('lens-set-${s.label}'),
                    label: Text(
                      d.text('stageChip', {
                        'label': s.label,
                        'object': s.object,
                      }),
                    ),
                    selected: _stage == s.label,
                    onSelected: _compared
                        ? null
                        : (_) => setState(() {
                            _stage = s.label;
                            _tried.add(s.label);
                            _playSim();
                          }),
                  ),
              ],
            ),
            if (_stage != null) _reading(d, d.stageFor(_stage!)),
            LxButton.primary(
              key: const Key('lens-compare'),
              onPressed: canCompare(_tried) && !_compared
                  ? () => setState(() {
                      _compared = true;
                      // 对照说的是预测的那一档：图和读数回到该档，三者同一个物距（PH-IN-181）。
                      _stage = d.stages.first.label;
                    })
                  : null,
              label: d.text('compare'),
            ),
          ],
          if (_compared) _comparison(d, firstResult),
        ],
      ),
    );
  }

  Widget _reading(LensData d, LensStage s) {
    final r = d.resultFor(s);
    final where = !r.imaged
        ? d.text('noImage')
        : r.virtual
        ? d.text('whereVirtual', {'image': r.image!})
        : d.text('whereReal', {'image': r.image!});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            key: const Key('lens-diagram'),
            painter: _LensPainter(
              s.object,
              r,
              d.focal,
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        Text(
          d.text('reading', {
            'object': s.object,
            'result': d.describe(r),
            'where': where,
          }),
        ),
        // 每一档都直说本档的成像规律（PH-IN-180）。
        Text(d.rule(s.object), key: const Key('lens-rule')),
      ],
    );
  }

  Widget _comparison(LensData d, LensResult r) {
    final j = judgePrediction(LensPrediction(_size!, _upright!, _virtual!), r);
    final all = j.size && j.upright && j.virtual;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          d.text('compareStage', {'object': d.stages.first.object}),
          key: const Key('lens-compare-stage'),
        ),
        if (!all)
          Text(
            d.text('correctItems', {
              'items': (j.size || j.upright || j.virtual)
                  ? [
                      if (j.size) d.text('itemSize'),
                      if (j.upright) d.text('itemUpright'),
                      if (j.virtual) d.text('itemVirtual'),
                    ].join(d.text('itemSep'))
                  : d.text('itemNone'),
            }),
          ),
        Text(d.conclusion(all, r, object: d.stages.first.object)),
        PhysicsSettlement(
          key: const Key('ch5l-settlement'),
          results: [j.size, j.upright, j.virtual],
          learned: [
            SettlementLearnedItem(
              title: d.text('title', {
                'unit': PhysicsCatalog.current.unit(5).title,
                'lesson': PhysicsCatalog.current.unit(5).lessons[2].title,
              }),
              explanation: d.conclusion(all, r, object: d.stages.first.object),
            ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class _LensPainter extends CustomPainter {
  _LensPainter(this.object, this.result, this.focal, this.color);

  final int object;
  final LensResult result;
  final int focal;
  final Color color;

  /// 光路示意（PH-IN-175）：主光轴、透镜、焦点 F 与 2F；物体箭头；两条特殊光线；
  /// 实像用实线倒立箭头，虚像用虚线正立箭头，画出来学生才看得见「像在哪」。
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final mid = size.width / 2;
    final y = size.height / 2;
    final unit = (size.width / 2 - 16) / (3 * focal);
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    final thin = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    // 主光轴与透镜
    canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), thin);
    canvas.drawLine(
      Offset(mid, 4),
      Offset(mid, size.height - 4),
      line..strokeWidth = 3,
    );
    line.strokeWidth = 2;
    // 焦点 F、2F 小刻度
    for (final k in [1, 2]) {
      for (final sign in [-1, 1]) {
        final x = mid + sign * k * focal * unit;
        canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), thin);
        // 刻度旁标「F」「2F」文字（PH-IN-178）。
        final tp = TextPainter(
          text: TextSpan(
            text: k == 1 ? 'F' : '2F',
            style: TextStyle(
              fontFamily: LxTheme.fontFamily,
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, y + 6));
      }
    }
    // 物体箭头（向上）
    const h = 28.0;
    final ox = mid - object * unit;
    _arrow(canvas, Offset(ox, y), Offset(ox, y - h), line);
    final tip = Offset(ox, y - h);
    final img = result.image;
    if (result.imaged && img != null) {
      final ix = result.virtual ? mid - img * unit : mid + img * unit;
      final ratio = img / object;
      final ih = (h * ratio).clamp(6.0, size.height / 2 - 6);
      final up = result.virtual;
      final itip = Offset(ix, up ? y - ih : y + ih);
      final dashed = result.virtual;
      // 光线 1：平行光轴射到透镜，再经过（或反向经过）像尖。
      final lensTop = Offset(mid, y - h);
      canvas.drawLine(tip, lensTop, line);
      // 光线 2：过光心的光线直接射向像尖方向。
      final center = Offset(mid, y);
      if (dashed) {
        canvas.drawLine(
          lensTop,
          Offset(
            size.width - 8,
            y -
                h +
                (size.width - 8 - mid) *
                    (itip.dy - lensTop.dy) /
                    (itip.dx - mid),
          ),
          line,
        );
        _dashed(canvas, lensTop, itip, thin);
        canvas.drawLine(
          tip,
          Offset(
            size.width - 8,
            y + (size.width - 8 - ox) * (center.dy - tip.dy) / (mid - ox),
          ),
          line,
        );
        _dashed(canvas, center, itip, thin);
      } else {
        canvas.drawLine(lensTop, itip, line);
        canvas.drawLine(tip, itip, line);
      }
      _arrow(
        canvas,
        Offset(ix, y),
        itip,
        dashed
            ? (Paint()
                ..color = color.withValues(alpha: 0.6)
                ..strokeWidth = 2)
            : line,
        dashed: dashed,
      );
    } else {
      // 物距等于焦距：出射光平行，不成像。
      final lensTop = Offset(mid, y - h);
      canvas.drawLine(tip, lensTop, line);
      canvas.drawLine(lensTop, Offset(size.width - 8, y - h), line);
    }
  }

  void _arrow(
    Canvas c,
    Offset from,
    Offset to,
    Paint p, {
    bool dashed = false,
  }) {
    if (dashed) {
      _dashed(c, from, to, p);
    } else {
      c.drawLine(from, to, p);
    }
    final dir = (to - from);
    if (dir.distance == 0) return;
    final n = dir / dir.distance;
    final perp = Offset(-n.dy, n.dx);
    c.drawLine(to, to - n * 7 + perp * 4, p);
    c.drawLine(to, to - n * 7 - perp * 4, p);
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p) {
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final n = d / len;
    for (var t = 0.0; t < len; t += 8) {
      c.drawLine(a + n * t, a + n * (t + 4 < len ? t + 4 : len), p);
    }
  }

  @override
  bool shouldRepaint(_LensPainter old) =>
      old.object != object || old.result != result;
}
