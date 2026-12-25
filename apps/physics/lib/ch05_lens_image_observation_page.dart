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
      title: d.text('title', {'unit': PhysicsCatalog.current.unit(5).title, 'lesson': PhysicsCatalog.current.unit(5).lessons[2].title}),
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
              for (final (v, t) in [(true, d.text('upright')), (false, d.text('inverted'))])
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
              for (final (v, t) in [(false, d.text('realImage')), (true, d.text('virtualImage'))])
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
                    label: Text(d.text('stageChip', {'label': s.label, 'object': s.object})),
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
                  ? () => setState(() => _compared = true)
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
          height: 80,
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
        Text(d.text('reading', {'object': s.object, 'result': d.describe(r), 'where': where})),
      ],
    );
  }

  Widget _comparison(LensData d, LensResult r) {
    final j = judgePrediction(LensPrediction(_size!, _upright!, _virtual!), r);
    final all = j.size && j.upright && j.virtual;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!all)
          Text(d.text('correctItems', {
            'items': [
              if (j.size) d.text('itemSize'),
              if (j.upright) d.text('itemUpright'),
              if (j.virtual) d.text('itemVirtual'),
            ].join(d.text('itemSep')),
          })),
        Text(d.conclusion(all, r)),
        PhysicsSettlement(
          key: const Key('ch5-lens-settlement'),
          results: [j.size, j.upright, j.virtual],
          learned: [
            SettlementLearnedItem(
              title: d.text('title', {
                'unit': PhysicsCatalog.current.unit(5).title,
                'lesson': PhysicsCatalog.current.unit(5).lessons[2].title,
              }),
              explanation: d.conclusion(all, r),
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

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final y = size.height / 2;
    final unit = (size.width / 2 - 16) / (3 * focal);
    final p = Paint()
      ..color = color
      ..strokeWidth = 3;
    canvas.drawLine(Offset(mid, 4), Offset(mid, size.height - 4), p);
    canvas.drawCircle(
      Offset(mid - object * unit, y),
      8,
      Paint()..color = color,
    );
    final img = result.image;
    if (result.imaged && img != null) {
      final x = result.virtual ? mid - img * unit : mid + img * unit;
      // 虚像：空心圆；实像：实心圆。大小随放缩变化。
      final radius = switch (result.size!) {
        LensSize.smaller => 5.0,
        LensSize.same => 8.0,
        LensSize.larger => 12.0,
      };
      canvas.drawCircle(
        Offset(x.clamp(8, size.width - 8), y),
        radius,
        Paint()
          ..color = color
          ..style = result.virtual ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_LensPainter old) =>
      old.object != object || old.result != result;
}
