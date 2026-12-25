// R7 三态传送带页面（PH-IN-39，依 round2/briefs/r7-state-conveyor.md）。
// 玩法：出「加热/冷却」牌让物质走到目标态；限步数不限时间；步数用完回到起点重来，不扣已得。
// 原创内容，自绘；玩法类型只借「卡牌＋路径拼接」。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';

import '../../core/physics_assets.dart';
import '../../physics_settlement.dart';
import '../template_common.dart';
import 't4_state.dart';

class StateConveyorPage extends StatefulWidget {
  const StateConveyorPage({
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
  State<StateConveyorPage> createState() => _StateConveyorPageState();
}

class _StateConveyorPageState extends State<StateConveyorPage> {
  StateConveyorData? _data;
  Object? _error;
  final Set<String> _played = {};
  StateScene? _scene;
  Matter _matter = Matter.solid;
  final List<Matter> _history = [];
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  int _misses = 0;
  int _hits = 0;
  bool _solved = false;
  bool _finished = false;
  String? _tip;
  String? _lastChange;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;

  /// 连错 2 次多给一步（降档）。
  int get _limit => _scene!.maxSteps + (_misses >= 2 ? 1 : 0);

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _init(parseStateConveyorData(widget.source!));
    } else {
      loadPhysicsString(physicsData('state_conveyor.json'))
          .then((s) {
            if (mounted) setState(() => _init(parseStateConveyorData(s)));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _init(StateConveyorData d) {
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

  void _enter(StateScene s) {
    _scene = s;
    _matter = s.start;
    _history.clear();
    _misses = 0;
    _solved = false;
    _tip = null;
    _lastChange = null;
  }

  String _stateName(StateConveyorData d, Matter m) => d.text(
    const {
      Matter.solid: 'stateSolid',
      Matter.liquid: 'stateLiquid',
      Matter.gas: 'stateGas',
    }[m]!,
  );

  void _play(StateCard c) {
    final d = _data!;
    final s = _scene!;
    if (_solved) return;
    final n = nextState(_matter, c, direct: s.direct);
    if (n == null) {
      setState(() => _tip = d.text('noPath'));
      return;
    }
    final from = _matter;
    final line = d.text('changeLine', {
      'a': _stateName(d, from),
      'b': _stateName(d, n),
      'name': changeName(from, n),
      'dir': d.text(absorbsHeat(from, n) ? 'absorb' : 'release'),
    });
    if (_readOnly) {
      // 只读版：自由演示，不限步数、不判定。
      setState(() {
        _history.add(from);
        _matter = n;
        _lastChange = line;
        _tip = null;
      });
      return;
    }
    _history.add(from);
    if (n == s.target) {
      setState(() {
        _matter = n;
        _lastChange = line;
        _tip = null;
        _solved = true;
        _hits++;
        _played.add(s.id);
        _results.add(_misses == 0);
        _learned.add(
          SettlementLearnedItem(title: s.material, explanation: s.explain),
        );
      });
      widget.onDone?.call(
        TemplateResult(
          templateId: 't4',
          sceneId: s.id,
          hit: true,
          misses: _misses,
        ),
      );
      return;
    }
    if (_history.length >= _limit) {
      // 步数用完：回到起点重来，不扣已得。
      final misses = _misses + 1;
      setState(() {
        _misses = misses;
        _matter = s.start;
        _history.clear();
        _lastChange = line;
        _tip = d.text('outOfSteps') + (misses >= 2 ? d.text('lowered') : '');
      });
      return;
    }
    setState(() {
      _matter = n;
      _lastChange = line;
      _tip = null;
    });
  }

  void _undo() {
    if (_history.isEmpty || _solved) return;
    setState(() {
      _matter = _history.removeLast();
      _lastChange = null;
      _tip = null;
    });
  }

  void _next() {
    final d = _data!;
    if (widget.sceneId != null || _hits >= d.groupSize) {
      setState(() => _finished = true);
      return;
    }
    final left = d.scenes.where((s) => !_played.contains(s.id)).toList();
    if (left.isEmpty) {
      setState(() => _finished = true);
      return;
    }
    setState(() => _enter(left.first));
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
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't4_state_conveyor',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: _finished
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  d.text('finished', {'n': _hits}),
                  key: const Key('state-finished'),
                ),
                const SizedBox(height: 12),
                PhysicsSettlement(
                  key: const Key('state-settlement'),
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
                Text(d.text(tierKey), key: const Key('state-tier')),
                if (!_readOnly) ...[
                  Text(
                    d.text('targetLabel', {
                      'm': s.material,
                      'from': _stateName(d, _matter),
                      'to': _stateName(d, s.target),
                    }),
                    key: const Key('state-target'),
                  ),
                  Text(
                    d.text('stepsLeft', {'n': _limit - _history.length}),
                    key: const Key('state-steps'),
                  ),
                ],
                const SizedBox(height: 8),
                // 三态图：当前状态实心，目标状态打星；加热往右走、冷却往左走。
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(
                    key: const Key('state-figure'),
                    painter: StateBeltPainter(
                      names: [
                        _stateName(d, Matter.solid),
                        _stateName(d, Matter.liquid),
                        _stateName(d, Matter.gas),
                      ],
                      current: _matter.index,
                      target: _readOnly ? null : s.target.index,
                      heat: d.text('heat'),
                      cool: d.text('cool'),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                Text(_stateName(d, _matter), key: const Key('state-current')),
                const SizedBox(height: 8),
                if (!_solved) ...[
                  LxButton.primary(
                    key: const Key('state-heat'),
                    label: d.text('heat'),
                    onPressed: () => _play(StateCard.heat),
                  ),
                  const SizedBox(height: 8),
                  LxButton.secondary(
                    key: const Key('state-cool'),
                    label: d.text('cool'),
                    onPressed: () => _play(StateCard.cool),
                  ),
                  if (!_readOnly && _history.isNotEmpty)
                    LxButton.secondary(
                      key: const Key('state-undo'),
                      label: d.text('undo'),
                      expand: false,
                      onPressed: _undo,
                    ),
                ],
                if (_lastChange != null)
                  Text(_lastChange!, key: const Key('state-change')),
                if (_tip != null) Text(_tip!, key: const Key('state-tip')),
                if (_readOnly)
                  Text(d.text('explain'), key: const Key('state-explain')),
                if (_solved) ...[
                  Text(d.text('solved'), key: const Key('state-solved')),
                  Text(s.explain, key: const Key('state-reason')),
                  Text(d.text('lesson'), key: const Key('state-lesson')),
                  const SizedBox(height: 8),
                  LxButton.primary(
                    key: const Key('state-next'),
                    label: d.text('next'),
                    onPressed: _next,
                  ),
                ],
              ],
            ),
    );
  }
}

/// 三态示意图：固、液、气三个格子；上方箭头标「加热」往右，下方箭头标「冷却」往左；
/// 固态与气态之间另有一条直达的弧线。当前状态实心，目标状态打星。
class StateBeltPainter extends CustomPainter {
  StateBeltPainter({
    required this.names,
    required this.current,
    required this.target,
    required this.heat,
    required this.cool,
    required this.color,
  });

  final List<String> names;
  final int current;
  final int? target;
  final String heat;
  final String cool;
  final Color color;

  void _text(Canvas c, String s, Offset center, Color col, double size,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: col,
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / 3;
    final boxY = size.height / 2 - 4;
    for (var i = 0; i < 3; i++) {
      final center = Offset(cw * (i + 0.5), boxY + 8);
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: cw - 28, height: 40),
        const Radius.circular(10),
      );
      final on = i == current;
      canvas.drawRRect(r, Paint()..color = on ? color : const Color(0xFFEEF3F8));
      canvas.drawRRect(
        r,
        Paint()
          ..color = target == i ? const Color(0xFFF9A825) : const Color(0xFF90A4AE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = target == i ? 3 : 1.5,
      );
      _text(canvas, names[i], center, on ? Colors.white : const Color(0xFF263238), 15,
          bold: true);
      if (target == i) {
        _text(canvas, '★', center + const Offset(0, -30), const Color(0xFFF9A825), 16);
      }
    }
    final arrow = Paint()
      ..color = const Color(0xFF607D8B)
      ..strokeWidth = 2;
    for (var i = 0; i < 2; i++) {
      final x0 = cw * (i + 0.5) + (cw - 28) / 2;
      final x1 = cw * (i + 1.5) - (cw - 28) / 2;
      // 加热：往右（上方）
      canvas.drawLine(Offset(x0 + 2, boxY - 2), Offset(x1 - 2, boxY - 2), arrow);
      canvas.drawLine(Offset(x1 - 2, boxY - 2), Offset(x1 - 8, boxY - 6), arrow);
      canvas.drawLine(Offset(x1 - 2, boxY - 2), Offset(x1 - 8, boxY + 2), arrow);
      _text(canvas, heat, Offset((x0 + x1) / 2, boxY - 12), const Color(0xFFD84315), 11);
      // 冷却：往左（下方）
      canvas.drawLine(Offset(x1 - 2, boxY + 18), Offset(x0 + 2, boxY + 18), arrow);
      canvas.drawLine(Offset(x0 + 2, boxY + 18), Offset(x0 + 8, boxY + 14), arrow);
      canvas.drawLine(Offset(x0 + 2, boxY + 18), Offset(x0 + 8, boxY + 22), arrow);
      _text(canvas, cool, Offset((x0 + x1) / 2, boxY + 30), const Color(0xFF1565C0), 11);
    }
    // 固态与气态之间的直达弧线（升华、凝华）。
    final path = Path()
      ..moveTo(cw * 0.5, boxY + 30)
      ..quadraticBezierTo(size.width / 2, size.height + 18, cw * 2.5, boxY + 30);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF90A4AE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(StateBeltPainter old) =>
      old.current != current || old.target != target;
}
