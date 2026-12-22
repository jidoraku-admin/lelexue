// T1 赛道测速场页面（PH-IN-39，依 round2/briefs/r3-speed-track.md）。
// 玩法：拖终点旗到指定位置，从画面读出路程与时间，填平均速度。
// 无倒计时、无扣分；错了只说原因，可再试；连错 2 次降一档。原创内容，CustomPainter 自绘。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../core/physics_assets.dart';
import '../../core/speed_answer.dart';
import '../template_common.dart';
import 'speed_track_data.dart';
import 't1_speed.dart';

class SpeedTrackPage extends StatefulWidget {
  const SpeedTrackPage({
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
  State<SpeedTrackPage> createState() => _SpeedTrackPageState();
}

class _SpeedTrackPageState extends State<SpeedTrackPage> {
  SpeedTrackData? _data;
  Object? _error;
  final Set<String> _played = {};
  final TextEditingController _answer = TextEditingController();
  SpeedScene? _scene;
  int _flag = 1;
  int _misses = 0;
  int _hits = 0;
  bool _solved = false;
  bool _finished = false;
  String? _tip;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseSpeedTrackData(widget.source!));
    } else {
      loadPhysicsString(physicsData('speed_track.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseSpeedTrackData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _init(SpeedTrackData d) {
    _data = d;
    final id = widget.sceneId;
    _enter(
      id == null
          ? d.scenes.first
          : d.scenes.firstWhere((s) => s.id == id, orElse: () => d.scenes.first),
    );
  }

  void _enter(SpeedScene s) {
    _scene = s;
    _flag = 1;
    _misses = 0;
    _solved = false;
    _tip = null;
    _answer.clear();
  }

  String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _drag(double dx, double width) {
    final cps = _scene!.checkpoints;
    final total = cps.last.s;
    final cur = cps[_flag].s + dx / width * total;
    setState(() => _flag = nearestCheckpoint(cps, cur).clamp(1, cps.length - 1));
  }

  void _submit() {
    final d = _data!;
    final s = _scene!;
    if (_flag != s.targetIndex) {
      setState(() => _tip = d.text('tipTarget', {'target': _num(s.targetS)}));
      return;
    }
    final truth = averageSpeedTo(s.checkpoints, _flag);
    final j = judgeSpeedAnswer(_answer.text, truth);
    if (j == SpeedJudgement.correct) {
      setState(() {
        _solved = true;
        _hits++;
        _tip = null;
        _played.add(s.id);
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
    // 格式问题不计入答错次数，改后再交。
    final counted = j != SpeedJudgement.unparsable;
    final misses = counted ? _misses + 1 : _misses;
    final lowered = tierAfterMissesGeneric(s.tier, misses) != s.tier;
    setState(() {
      _misses = misses;
      _tip =
          d.text(switch (j) {
            SpeedJudgement.wrongValue => 'tipWrongValue',
            SpeedJudgement.wrongUnit => 'tipWrongUnit',
            SpeedJudgement.missingUnit => 'tipMissingUnit',
            _ => 'tipUnparsable',
          }) +
          (counted && lowered ? d.text('tipLowered') : '');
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
    final cp = s.checkpoints[_flag];
    final tierKey = const ['tierBasic', 'tierStandard', 'tierAdvanced'][s.tier];
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('t1-finished'),
                ),
                const SizedBox(height: 12),
                LxButton.primary(
                  key: const Key('t1-again'),
                  label: d.text('again'),
                  onPressed: _again,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  _readOnly
                      ? d.text('dragHint')
                      : d.text('goal', {'target': _num(s.targetS)}),
                ),
                Text(d.text(tierKey), key: const Key('t1-tier')),
                const SizedBox(height: 8),
                if (!_readOnly) Text(d.text('dragHint')),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    key: const Key('t1-track'),
                    onHorizontalDragUpdate: _solved
                        ? null
                        : (e) => _drag(e.delta.dx, c.maxWidth),
                    child: CustomPaint(
                      size: Size(c.maxWidth, 110),
                      painter: _TrackPainter(
                        checkpoints: s.checkpoints,
                        flag: _flag,
                        ink: Theme.of(context).colorScheme.onSurface,
                        accent: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                Text(
                  d.text('readout', {'s': _num(cp.s), 't': _num(cp.t)}),
                  key: const Key('t1-readout'),
                ),
                const SizedBox(height: 8),
                if (_readOnly)
                  Text(
                    d.text('explain', {
                      's': _num(cp.s),
                      't': _num(cp.t),
                      'v': _num(averageSpeedTo(s.checkpoints, _flag)),
                    }),
                    key: const Key('t1-explain'),
                  )
                else ...[
                  Text(
                    d.text('formula', {'s': _num(cp.s), 't': _num(cp.t)}),
                    key: const Key('t1-formula'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('t1-answer'),
                    controller: _answer,
                    enabled: !_solved,
                    decoration: InputDecoration(
                      labelText: d.text('answerLabel'),
                      hintText: d.text('answerHint'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!_solved)
                    LxButton.primary(
                      key: const Key('t1-submit'),
                      label: d.text('submit'),
                      onPressed: _submit,
                    ),
                  if (_tip != null) Text(_tip!, key: const Key('t1-tip')),
                  if (_solved) ...[
                    Text(d.text('solved'), key: const Key('t1-solved')),
                    Text(d.text('lesson'), key: const Key('t1-lesson')),
                    const SizedBox(height: 8),
                    LxButton.primary(
                      key: const Key('t1-next'),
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

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.checkpoints,
    required this.flag,
    required this.ink,
    required this.accent,
  });

  final List<Checkpoint> checkpoints;
  final int flag;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final total = checkpoints.last.s;
    double x(double s) => 12 + s / total * (size.width - 24);
    const y = 70.0;
    final line = Paint()
      ..color = ink
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x(0), y), Offset(x(total), y), line);
    for (final c in checkpoints) {
      canvas.drawLine(Offset(x(c.s), y - 6), Offset(x(c.s), y + 6), line);
      final tp = TextPainter(
        text: TextSpan(
          text: '${c.s.round()}',
          style: TextStyle(color: ink, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x(c.s) - tp.width / 2, y + 8));
    }
    // 小车停在旗处。
    final fx = x(checkpoints[flag].s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fx - 14, y - 22, 28, 14),
        const Radius.circular(4),
      ),
      Paint()..color = accent.withValues(alpha: 0.6),
    );
    // 终点旗。
    canvas.drawLine(
      Offset(fx, y),
      Offset(fx, 18),
      Paint()
        ..color = accent
        ..strokeWidth = 2,
    );
    canvas.drawRect(Rect.fromLTWH(fx, 18, 16, 10), Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.flag != flag || old.checkpoints != checkpoints;
}
