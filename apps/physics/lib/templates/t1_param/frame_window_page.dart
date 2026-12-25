// R4 窗外列车页面（PH-IN-39，依 round2/briefs/r4-frame-window.md）。
// 玩法：点选参照物，窗外物体的相对运动随之变化；选对参照物达成目标。
// 无倒计时、无扣分；错了只说原因，可再试；连错 2 次降一档。原创内容，自绘。
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../physics_settlement.dart';
import '../template_common.dart';
import 't1_frame.dart';

class FrameWindowPage extends StatefulWidget {
  const FrameWindowPage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
  });

  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<FrameWindowPage> createState() => _FrameWindowPageState();
}

class _FrameWindowPageState extends State<FrameWindowPage>
    with SingleTickerProviderStateMixin {
  FrameWindowData? _data;
  Object? _error;
  final Set<String> _played = {};
  FrameScene? _scene;
  String? _refId;
  int _misses = 0;
  int _hits = 0;
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  bool _solved = false;
  bool _finished = false;
  String? _tip;
  late final Ticker _ticker;
  double _phase = 0;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    // 画面动画：位移只用于显示，不累计、不入存档。
    _ticker = createTicker((e) {
      if (mounted) setState(() => _phase = e.inMilliseconds / 1000.0);
    })..start();
    if (widget.source != null) {
      _init(parseFrameWindowData(widget.source!));
    } else {
      loadPhysicsString(physicsData('frame_window.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseFrameWindowData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _init(FrameWindowData d) {
    _data = d;
    final id = widget.sceneId;
    _enter(
      id == null
          ? d.scenes.first
          : d.scenes.firstWhere(
              (s) => s.id == id,
              orElse: () => d.scenes.first,
            ),
    );
  }

  void _enter(FrameScene s) {
    _scene = s;
    _refId = null;
    _misses = 0;
    _solved = false;
    _tip = null;
  }

  void _submit() {
    final d = _data!;
    final s = _scene!;
    final ref = _refId;
    if (ref == null) {
      setState(() => _tip = d.text('tipPick'));
      return;
    }
    if (frameHit(s, ref)) {
      setState(() {
        _solved = true;
        _hits++;
        _tip = null;
        _played.add(s.id);
        _results.add(_misses == 0);
        _learned.add(
          SettlementLearnedItem(
            title: '参照物：${s.target.label}',
            explanation: s.explain,
          ),
        );
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't1',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
      return;
    }
    final r = s.refs.firstWhere((r) => r.id == ref);
    final w = motionWord(relativeVelocity(s.target.velocity, r.velocity));
    final misses = _misses + 1;
    final lowered = tierAfterMissesGeneric(s.tier, misses) != s.tier;
    setState(() {
      _misses = misses;
      _tip =
          d.text('tipMiss', {
            'ref': r.label,
            'obj': s.target.label,
            'word': d.word(w),
          }) +
          (lowered ? d.text('tipLowered') : '');
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null || _hits >= d.groupSize) {
      setState(() => _finished = true);
      return;
    }
    final cap = tierAfterMissesGeneric(_scene!.tier, _misses);
    final left = d.scenes.where((s) => !_played.contains(s.id)).toList();
    if (left.isEmpty) {
      setState(() => _finished = true);
      return;
    }
    final pick = left.firstWhere(
      (s) => s.tier <= cap || cap == _scene!.tier,
      orElse: () => left.first,
    );
    setState(() => _enter(pick));
  }

  void _again() {
    final d = _data!;
    setState(() {
      _played.clear();
      _results.clear();
      _learned.clear();
      _hits = 0;
      _finished = false;
      _enter(d.scenes.first);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? const LxEmptyState(message: '题目暂时没有加载出来，请稍后再试。')
              : const CircularProgressIndicator(),
        ),
      );
    }
    final s = _scene!;
    final tierKey = const ['tierBasic', 'tierStandard', 'tierAdvanced'][s.tier];
    final ref = s.refs.where((r) => r.id == _refId).firstOrNull;
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't1_frame_window',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('fw-finished'),
                ),
                const SizedBox(height: 12),
                PhysicsSettlement(
                  key: const Key('fw-settlement'),
                  results: _results,
                  learned: _learned,
                  onReplay: _again,
                  onBackToLesson: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(d.text('goal')),
                Text(d.text(tierKey), key: const Key('fw-tier')),
                if (!_readOnly)
                  Text(
                    d.text('targetLine', {
                      'obj': s.target.label,
                      'word': d.word(s.expect),
                    }),
                    key: const Key('fw-target'),
                  ),
                const SizedBox(height: 8),
                CustomPaint(
                  key: const Key('fw-window'),
                  size: const Size(double.infinity, 110),
                  painter: _WindowPainter(
                    things: s.objects,
                    refV: ref?.velocity ?? 0,
                    phase: _phase,
                    ink: Theme.of(context).colorScheme.onSurface,
                    accent: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(d.text('refHint')),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in s.refs)
                      _refId == r.id
                          ? LxButton.primary(
                              key: Key('fw-ref-${r.id}'),
                              label: r.label,
                              expand: false,
                              onPressed: () {},
                            )
                          : LxButton.secondary(
                              key: Key('fw-ref-${r.id}'),
                              label: r.label,
                              expand: false,
                              onPressed: _solved
                                  ? null
                                  : () => setState(() => _refId = r.id),
                            ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ref == null
                      ? d.text('noRef')
                      : d.text('viewLine', {
                          'ref': ref.label,
                          'obj': s.target.label,
                          'word': d.word(
                            motionWord(
                              relativeVelocity(s.target.velocity, ref.velocity),
                            ),
                          ),
                        }),
                  key: const Key('fw-view'),
                ),
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(
                    d.text('explain', {'obj': s.target.label}),
                    key: const Key('fw-explain'),
                  )
                else ...[
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('fw-submit'),
                      label: d.text('submit'),
                      onPressed: _submit,
                    ),
                  if (_tip != null) Text(_tip!, key: const Key('fw-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('fw-solved')),
                    Text(s.explain, key: const Key('fw-reason')),
                    Text(d.text('lesson'), key: const Key('fw-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('fw-next'),
                      label: d.text('again'),
                      onPressed: _next,
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter({
    required this.things,
    required this.refV,
    required this.phase,
    required this.ink,
    required this.accent,
  });

  final List<FrameThing> things;
  final double refV;
  final double phase;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Offset.zero & size, frame);
    canvas.clipRect(Offset.zero & size);
    final fill = Paint()..color = accent.withValues(alpha: 0.75);
    for (var i = 0; i < things.length; i++) {
      final rel = relativeVelocity(things[i].velocity, refV);
      // 相对速度换算成画面像素速度；循环位移，只读。
      final w = size.width;
      final x = (w * 0.3 + rel * 4 * phase) % w;
      final y = size.height * (0.35 + 0.3 * i / things.length);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x < 0 ? x + w : x, y, 44, 24),
          const Radius.circular(4),
        ),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_WindowPainter old) =>
      old.phase != phase || old.refV != refV || old.things != things;
}
