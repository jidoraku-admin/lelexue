// R12 称量与鉴宝（PH-IN-39，依 round2/briefs/r12-weigh-appraise.md，模板 T6）。
// 玩法：左盘放宝石，往右盘放砝码、拨游码称质量；放进量筒读体积；算密度并对照密度表鉴宝。
// 无倒计时，答错可再试，不扣已得。原创内容，自绘。
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import '../../feedback_entry.dart';
import '../../physics_settlement.dart';

import '../../core/physics_assets.dart';
import '../t3_gauge/t3_gauge.dart';
import '../template_checks.dart';
import '../template_common.dart';
import 't6_weigh.dart';

const weighTextKeys = [
  'pageTitle',
  'stepWeigh',
  'stepVolume',
  'stepDensity',
  'stepAppraise',
  'goalWeigh',
  'tipRight',
  'tipLeft',
  'balancedNow',
  'tilt',
  'pans',
  'weightsLabel',
  'undo',
  'clear',
  'riderPlus',
  'riderMinus',
  'record',
  'recorded',
  'goalVolume',
  'put',
  'v0Label',
  'v1Label',
  'readoutOf',
  'checkVolume',
  'volumeHit',
  'volumeMiss',
  'volumeHint',
  'needPut',
  'goalDensity',
  'densityInput',
  'checkDensity',
  'densityNeed',
  'densityHit',
  'densityMiss',
  'densityHint',
  'goalAppraise',
  'matchLine',
  'noMatch',
  'real',
  'fake',
  'appraiseRealRight',
  'appraiseFakeRight',
  'appraiseWrong',
  'collected',
  'solvedOnly',
  'next',
  'finished',
  'again',
  'lowered',
  'explain',
  'loadError',
];

enum WeighStep { weigh, volume, density, appraise }

/// goal 对应要走的步骤（一屏一步）。
const weighGoalSteps = {
  'mass': [WeighStep.weigh],
  'volume': [WeighStep.volume],
  'density': [WeighStep.weigh, WeighStep.volume, WeighStep.density],
  'appraise': [
    WeighStep.weigh,
    WeighStep.volume,
    WeighStep.density,
    WeighStep.appraise,
  ],
};

class WeighScene {
  const WeighScene({
    required this.id,
    required this.name,
    required this.massG,
    required this.volCm3,
    required this.claimed,
    required this.weightSet,
    required this.maxMl,
    required this.division,
    required this.v0,
    required this.goal,
    required this.explain,
  });

  final String id, name;
  final double massG, volCm3;
  final String? claimed;
  final List<double> weightSet;
  final double maxMl, division, v0;
  final String goal;
  final String explain;

  GaugeSpec get gauge => GaugeSpec(
    kind: 'cylinder',
    min: 0,
    max: maxMl,
    division: division,
    unit: 'mL',
  );

  double get v1 => v0 + volCm3;
  double get rho => density(massG, volCm3);
  List<WeighStep> get steps => weighGoalSteps[goal]!;
}

class WeighData implements TemplateData {
  const WeighData({
    required this.id,
    required this.texts,
    required this.scenes,
    required this.groupSize,
    required this.riderMax,
    required this.riderStep,
  });

  @override
  final String id;
  @override
  final Map<String, String> texts;
  final List<WeighScene> scenes;
  final int groupSize;
  final double riderMax, riderStep;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

WeighData parseWeighData(String source, Map<String, double> table) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, weighTextKeys, 'weigh_appraise');
  final raw = (root as Map)['scenes'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('weigh_appraise：缺少 scenes');
  }
  final riderMax = (root['riderMax'] as num?)?.toDouble() ?? 5.0;
  final riderStep = (root['riderStep'] as num?)?.toDouble() ?? 0.2;
  if (riderMax <= 0 || riderStep <= 0) {
    throw const FormatException('weigh_appraise：游码参数不合法');
  }
  final entries = <(int, WeighScene)>[];
  for (final s in raw) {
    if (s is! Map) throw const FormatException('weigh_appraise：scene 须为对象');
    final id = s['id'];
    final order = s['order'];
    final goal = s['goal'];
    final item = s['item'];
    final ws = s['weightSet'];
    final cyl = s['cylinder'];
    if (id is! String ||
        order is! int ||
        goal is! String ||
        !weighGoalSteps.containsKey(goal) ||
        item is! Map ||
        ws is! List ||
        ws.isEmpty ||
        ws.any((e) => e is! num || e <= 0) ||
        cyl is! Map) {
      throw const FormatException('weigh_appraise：scene 字段不合法');
    }
    final name = item['name'];
    final mass = item['massG'];
    final vol = item['volCm3'];
    final claimed = item['claimed'];
    final maxMl = cyl['maxMl'];
    final div = cyl['division'];
    final v0 = cyl['v0'];
    if (name is! String ||
        mass is! num ||
        mass <= 0 ||
        vol is! num ||
        vol <= 0 ||
        maxMl is! num ||
        div is! num ||
        div <= 0 ||
        v0 is! num ||
        v0 < 0) {
      throw FormatException('weigh_appraise：scene $id 的物品或量筒不合法');
    }
    if (claimed != null && claimed is! String) {
      throw FormatException('weigh_appraise：scene $id 的 claimed 须为字符串');
    }
    final weights = [for (final e in ws) (e as num).toDouble()];
    if (!canBalance(weights, riderMax, riderStep, mass.toDouble())) {
      throw FormatException('weigh_appraise：scene $id 的砝码称不出质量');
    }
    // 放入宝石后水面不得超出量程，且体积须是分度值的整数倍（可读）。
    if (v0 + vol > maxMl) {
      throw FormatException('weigh_appraise：scene $id 的水面超出量程');
    }
    final q = vol / div;
    if ((q - q.round()).abs() > 1e-9 ||
        (v0 / div - (v0 / div).round()).abs() > 1e-9) {
      throw FormatException('weigh_appraise：scene $id 的体积不是分度值整数倍');
    }
    if (goal == 'appraise') {
      if (claimed == null || !table.containsKey(claimed)) {
        throw FormatException('weigh_appraise：scene $id 的 claimed 不在密度表里');
      }
    }
    if (goal == 'appraise' || goal == 'density') {
      final rho = density(mass.toDouble(), vol.toDouble());
      if (matchSubstance(rho, table) == null) {
        throw FormatException('weigh_appraise：scene $id 的密度对不上任何物质');
      }
    }
    entries.add((
      order,
      WeighScene(
        id: id,
        name: name,
        massG: mass.toDouble(),
        volCm3: vol.toDouble(),
        claimed: claimed as String?,
        weightSet: weights,
        maxMl: maxMl.toDouble(),
        division: div.toDouble(),
        v0: v0.toDouble(),
        goal: goal,
        explain: (s['explain'] as String?) ?? '',
      ),
    ));
  }
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  final group = root['groupSize'];
  return WeighData(
    id: (root['id'] as String?) ?? 'weigh_appraise',
    texts: texts,
    scenes: [for (final e in entries) e.$2],
    groupSize: group is int && group > 0 ? group : 5,
    riderMax: riderMax,
    riderStep: riderStep,
  );
}

String _g(double x) => x.toStringAsFixed(1);

class T6WeighPage extends StatefulWidget {
  const T6WeighPage({
    super.key,
    this.sceneId,
    this.mode = TemplateMode.practice,
    this.onDone,
    this.source,
    this.tableSource,
    this.check,
    this.onCheckPassed,
    this.checkSource,
    this.checkMappingSource,
  });

  /// 过关考验（R10）：给出则一组结束后在结算处接 2–3 道题；为空保持原流程。
  final CheckSpec? check;
  final VoidCallback? onCheckPassed;

  /// 测试注入：考验题库与映射 JSON。
  final String? checkSource;
  final String? checkMappingSource;

  final String? sceneId;
  final TemplateMode mode;
  final TemplateDone? onDone;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;
  final String? tableSource;

  @override
  State<T6WeighPage> createState() => _T6WeighPageState();
}

class _T6WeighPageState extends State<T6WeighPage> {
  WeighData? _data;
  Map<String, double> _table = const {};
  Object? _error;
  final Set<String> _played = {};
  WeighScene? _scene;
  int _stepIdx = 0;
  final List<int> _weights = []; // 右盘砝码（砝码盒下标）
  double _rider = 0;
  double? _mass; // 已记下的质量
  bool _put = false;
  double _v0Read = 0, _v1Read = 0;
  double? _vol;
  final _rhoCtl = TextEditingController();
  double? _rhoTruth;
  String? _matched;
  int _misses = 0;
  int _totalMisses = 0;
  int _hits = 0;
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  bool _solved = false;
  bool _finished = false;
  String? _tip;
  String? _hint;

  bool get _readOnly => widget.mode == TemplateMode.readOnly;
  WeighStep get _step => _scene!.steps[_stepIdx];

  /// 三个入口用同一个引擎，标题按场景目标区分：天平读数、测密度、鉴宝。
  String _pageTitle(WeighData d) {
    final key = switch (_scene?.goal) {
      'mass' => 'pageTitleMass',
      'density' => 'pageTitleDensity',
      'appraise' => 'pageTitleAppraise',
      _ => 'pageTitle',
    };
    return d.texts.containsKey(key) ? d.text(key) : d.text('pageTitle');
  }

  double get _rightG =>
      balanceMass([for (final i in _weights) _scene!.weightSet[i]], _rider);

  @override
  void initState() {
    super.initState();
    if (widget.source != null && widget.tableSource != null) {
      _init(widget.source!, widget.tableSource!);
    } else {
      Future.wait([
            widget.source != null
                ? Future.value(widget.source!)
                : loadPhysicsString(physicsData('weigh_appraise.json')),
            widget.tableSource != null
                ? Future.value(widget.tableSource!)
                : loadPhysicsString(physicsData('substance_table.json')),
          ])
          .then((r) {
            if (mounted) setState(() => _init(r[0], r[1]));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  void dispose() {
    _rhoCtl.dispose();
    super.dispose();
  }

  void _init(String src, String tableSrc) {
    _table = parseSubstanceTable(jsonDecode(tableSrc));
    final d = parseWeighData(src, _table);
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

  void _enter(WeighScene s) {
    _scene = s;
    _stepIdx = 0;
    _weights.clear();
    _rider = 0;
    _mass = null;
    _put = false;
    _v0Read = (s.maxMl / 2).roundToDouble();
    _v1Read = _v0Read;
    _vol = null;
    _rhoCtl.clear();
    _rhoTruth = null;
    _matched = null;
    _misses = 0;
    _totalMisses = 0;
    _solved = false;
    _tip = null;
    _hint = null;
  }

  // ---- 称质量 ----
  void _addWeight(int i) {
    if (_weights.contains(i) || _mass != null) return;
    setState(() => _weights.add(i));
  }

  void _undo() {
    if (_weights.isEmpty || _mass != null) return;
    setState(() => _weights.removeLast());
  }

  void _clearPan() {
    if (_mass != null) return;
    setState(() {
      _weights.clear();
      _rider = 0;
    });
  }

  void _moveRider(double delta) {
    if (_mass != null) return;
    final d = _data!;
    setState(() {
      _rider = ((_rider + delta) / d.riderStep).round() * d.riderStep;
      _rider = _rider.clamp(0.0, d.riderMax).toDouble();
    });
  }

  void _record() {
    final s = _scene!;
    if (!balanced(s.massG, _rightG)) return;
    setState(() {
      _mass = _rightG;
      _completeStep();
    });
  }

  // ---- 量体积 ----
  void _bump(bool isV0, double delta) {
    if (_vol != null) return;
    final s = _scene!;
    setState(() {
      if (isV0) {
        _v0Read = (_v0Read + delta).clamp(0.0, s.maxMl).toDouble();
      } else {
        _v1Read = (_v1Read + delta).clamp(0.0, s.maxMl).toDouble();
      }
      _tip = null;
    });
  }

  void _checkVolume() {
    final d = _data!;
    final s = _scene!;
    if (!_put) {
      setState(() => _tip = d.text('needPut'));
      return;
    }
    final ok =
        gaugeCorrect(s.gauge, _v0Read, s.v0) &&
        gaugeCorrect(s.gauge, _v1Read, s.v1);
    if (ok) {
      setState(() {
        _vol = cylinderRise(_v0Read, _v1Read);
        _tip = null;
        _hint = null;
        _completeStep();
      });
      return;
    }
    setState(() {
      _misses++;
      _totalMisses++;
      _tip = d.text('volumeMiss');
      if (_misses >= 2) {
        final e = s.division;
        _hint =
            d.text('volumeHint', {
              'a': _g(s.v0 - e),
              'b': _g(s.v0 + e),
              'c': _g(s.v1 - e),
              'd': _g(s.v1 + e),
            }) +
            d.text('lowered');
      }
    });
  }

  // ---- 算密度 ----
  void _checkDensity() {
    final d = _data!;
    final ans = double.tryParse(_rhoCtl.text.trim().replaceAll('，', '.'));
    if (ans == null) {
      setState(() => _tip = d.text('densityNeed'));
      return;
    }
    final truth = density(_mass!, _vol!);
    if (densityAnswerOk(ans, truth)) {
      setState(() {
        _rhoTruth = truth;
        _matched = matchSubstance(truth, _table);
        _tip = null;
        _hint = null;
        _misses = 0;
        _completeStep();
      });
      return;
    }
    setState(() {
      _misses++;
      _totalMisses++;
      _tip = d.text('densityMiss');
      if (_misses >= 2) {
        _hint =
            d.text('densityHint', {
              'm': _g(_mass!),
              'v': _vol!.toStringAsFixed(0),
              'rho': _g(truth),
            }) +
            d.text('lowered');
      }
    });
  }

  // ---- 鉴宝 ----
  void _appraise(bool saysReal) {
    final d = _data!;
    final s = _scene!;
    final isReal = _matched == s.claimed;
    if (saysReal == isReal) {
      setState(() {
        _tip = null;
        _completeStep();
      });
      return;
    }
    setState(() {
      _misses++;
      _totalMisses++;
      _tip = d.text('appraiseWrong', {'claimed': s.claimed ?? ''});
    });
  }

  /// 本步完成：还有下一步就翻到下一屏，否则整件完成。
  void _completeStep() {
    final s = _scene!;
    if (_stepIdx + 1 < s.steps.length) {
      _stepIdx++;
      _misses = 0;
      _tip = null;
      _hint = null;
    } else {
      _solvedNow();
    }
  }

  void _solvedNow() {
    final s = _scene!;
    _solved = true;
    _hits++;
    _played.add(s.id);
    _results.add(_totalMisses == 0);
    _learned.add(SettlementLearnedItem(title: s.name, explanation: s.explain));
    widget.onDone?.call(
      TemplateResult(
        templateId: 't6',
        sceneId: s.id,
        hit: true,
        misses: _totalMisses,
      ),
    );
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

  Widget _stepper(
    WeighData d,
    String prefix,
    String labelKey,
    double value, {
    required bool enabled,
    required bool isV0,
  }) {
    Widget b(String k, String t, double delta) => LxButton.secondary(
      key: Key('$prefix-$k'),
      label: t,
      expand: false,
      onPressed: enabled ? () => _bump(isV0, delta) : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d.text(labelKey)),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            b('m10', '−10', -10),
            b('m1', '−1', -1),
            Text(
              d.text('readoutOf', {
                'label': d.text(labelKey),
                'v': value.toStringAsFixed(0),
              }),
              key: Key('$prefix-val'),
            ),
            b('p1', '+1', 1),
            b('p10', '+10', 10),
          ],
        ),
      ],
    );
  }

  Widget _weighBody(WeighData d, WeighScene s) {
    final right = _rightG;
    final tilt = beamTilt(s.massG, right);
    final ok = balanced(s.massG, right);
    final tip = _mass != null
        ? null
        : ok
        ? d.text('balancedNow')
        : right > s.massG
        ? d.text('tipRight')
        : d.text('tipLeft');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d.text('goalWeigh', {'name': s.name}), key: const Key('w-goal')),
        const SizedBox(height: 8),
        DragTarget<int>(
          onAcceptWithDetails: (details) => _addWeight(details.data),
          builder: (context, candidate, rejected) => CustomPaint(
            key: const Key('w-balance'),
            size: const Size(double.infinity, 150),
            painter: BalancePainter(
              tiltDeg: tilt,
              ink: Theme.of(context).colorScheme.onSurface,
              accent: Theme.of(context).colorScheme.primary,
              mark: Theme.of(context).colorScheme.error,
              rightWeights: [for (final i in _weights) s.weightSet[i]],
              highlight: candidate.isNotEmpty,
            ),
          ),
        ),
        Text(
          d.text('tilt', {'deg': tilt.toStringAsFixed(1)}),
          key: const Key('w-tilt'),
        ),
        Text(
          d.text('pans', {
            'w': _g(balanceMass([for (final i in _weights) s.weightSet[i]], 0)),
            'r': _g(_rider),
            'm': _g(right),
          }),
          key: const Key('w-pans'),
        ),
        const SizedBox(height: 8),
        Text(d.text('weightsLabel')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < s.weightSet.length; i++)
              if (!_weights.contains(i) && _mass == null)
                Draggable<int>(
                  key: Key('w-weight-$i'),
                  data: i,
                  feedback: Material(
                    child: Chip(label: Text('${_g(s.weightSet[i])} g')),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: Chip(label: Text('${_g(s.weightSet[i])} g')),
                  ),
                  child: GestureDetector(
                    onTap: () => _addWeight(i),
                    child: Chip(label: Text('${_g(s.weightSet[i])} g')),
                  ),
                ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            LxButton.secondary(
              key: const Key('w-rider-minus'),
              label: d.text('riderMinus'),
              expand: false,
              onPressed: _mass == null ? () => _moveRider(-d.riderStep) : null,
            ),
            LxButton.secondary(
              key: const Key('w-rider-plus'),
              label: d.text('riderPlus'),
              expand: false,
              onPressed: _mass == null ? () => _moveRider(d.riderStep) : null,
            ),
            LxButton.secondary(
              key: const Key('w-undo'),
              label: d.text('undo'),
              expand: false,
              onPressed: _weights.isEmpty || _mass != null ? null : _undo,
            ),
            LxButton.secondary(
              key: const Key('w-clear'),
              label: d.text('clear'),
              expand: false,
              onPressed: _mass == null ? _clearPan : null,
            ),
          ],
        ),
        if (tip != null) Text(tip, key: const Key('w-balance-tip')),
        if (!_readOnly && ok && _mass == null) ...[
          const SizedBox(height: 8),
          LxButton.primary(
            key: const Key('w-record'),
            label: d.text('record'),
            onPressed: _record,
          ),
        ],
      ],
    );
  }

  Widget _volumeBody(WeighData d, WeighScene s) {
    final water = _put ? s.v1 : s.v0;
    final done = _vol != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d.text('goalVolume', {'name': s.name}), key: const Key('w-goal')),
        const SizedBox(height: 8),
        CustomPaint(
          key: const Key('w-cylinder'),
          size: const Size(double.infinity, 180),
          painter: CylinderPainter(
            maxMl: s.maxMl,
            division: s.division,
            waterMl: water,
            hasItem: _put,
            ink: Theme.of(context).colorScheme.onSurface,
            accent: Theme.of(context).colorScheme.primary,
            mark: Theme.of(context).colorScheme.error,
          ),
        ),
        if (!_put)
          LxButton.secondary(
            key: const Key('w-put'),
            label: d.text('put'),
            onPressed: () => setState(() => _put = true),
          ),
        if (_readOnly && _put)
          Text(
            d.text('volumeHit', {'v': s.volCm3.toStringAsFixed(0)}),
            key: const Key('w-volume-ro'),
          ),
        if (!_readOnly) ...[
          _stepper(d, 'w-v0', 'v0Label', _v0Read, enabled: !done, isV0: true),
          if (_put)
            _stepper(
              d,
              'w-v1',
              'v1Label',
              _v1Read,
              enabled: !done,
              isV0: false,
            ),
          const SizedBox(height: 8),
          if (!done)
            LxButton.primary(
              key: const Key('w-vcheck'),
              label: d.text('checkVolume'),
              onPressed: _checkVolume,
            ),
        ],
      ],
    );
  }

  Widget _densityBody(WeighData d, WeighScene s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          d.text('goalDensity', {
            'm': _g(_mass!),
            'v': _vol!.toStringAsFixed(0),
          }),
          key: const Key('w-goal'),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('w-rho'),
          controller: _rhoCtl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: d.text('densityInput')),
          enabled: !_solved,
        ),
        const SizedBox(height: 8),
        if (_rhoTruth != null)
          Text(
            _matched == null
                ? d.text('noMatch', {'rho': _g(_rhoTruth!)})
                : d.text('matchLine', {
                    'rho': _g(_rhoTruth!),
                    'name': _matched!,
                  }),
            key: const Key('w-match'),
          ),
        if (_rhoTruth == null)
          LxButton.primary(
            key: const Key('w-rcheck'),
            label: d.text('checkDensity'),
            onPressed: _checkDensity,
          ),
      ],
    );
  }

  Widget _appraiseBody(WeighData d, WeighScene s) {
    final rho = _rhoTruth!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          d.text('densityHit', {'rho': _g(rho)}),
          key: const Key('w-rho-ok'),
        ),
        Text(
          _matched == null
              ? d.text('noMatch', {'rho': _g(rho)})
              : d.text('matchLine', {'rho': _g(rho), 'name': _matched!}),
          key: const Key('w-match'),
        ),
        const SizedBox(height: 8),
        Text(
          d.text('goalAppraise', {'claimed': s.claimed ?? ''}),
          key: const Key('w-goal'),
        ),
        Wrap(
          spacing: 8,
          children: [
            LxButton.secondary(
              key: const Key('w-real'),
              label: d.text('real'),
              expand: false,
              onPressed: _solved ? null : () => _appraise(true),
            ),
            LxButton.secondary(
              key: const Key('w-fake'),
              label: d.text('fake'),
              expand: false,
              onPressed: _solved ? null : () => _appraise(false),
            ),
          ],
        ),
      ],
    );
  }

  String _stepTitle(WeighData d) => d.text(switch (_step) {
    WeighStep.weigh => 'stepWeigh',
    WeighStep.volume => 'stepVolume',
    WeighStep.density => 'stepDensity',
    WeighStep.appraise => 'stepAppraise',
  });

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
    Widget body;
    if (_finished) {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(d.text('finished', {'n': _hits}), key: const Key('w-finished')),
          if (widget.check != null)
            TemplateChecks(
              onFirstTry: (r) {
                    if (mounted) setState(() => _results.addAll(r));
                  },
                  spec: widget.check!,
              onPassed: widget.onCheckPassed ?? () {},
              source: widget.checkSource,
              mappingSource: widget.checkMappingSource,
            ),
          const SizedBox(height: 12),
          PhysicsSettlement(
            key: const Key('w-settlement'),
            results: _results,
            learned: _learned,
            onReplay: _again,
            onBackToLesson: () => Navigator.of(context).maybePop(),
          ),
        ],
      );
    } else {
      final Widget stepBody;
      switch (_step) {
        case WeighStep.weigh:
          stepBody = _weighBody(d, s);
        case WeighStep.volume:
          stepBody = _volumeBody(d, s);
        case WeighStep.density:
          stepBody = _densityBody(d, s);
        case WeighStep.appraise:
          stepBody = _appraiseBody(d, s);
      }
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_stepTitle(d), key: const Key('w-step')),
          const SizedBox(height: 4),
          if (_mass != null)
            Text(
              d.text('recorded', {'m': _g(_mass!)}),
              key: const Key('w-recorded'),
            ),
          if (_vol != null)
            Text(
              d.text('volumeHit', {'v': _vol!.toStringAsFixed(0)}),
              key: const Key('w-volume-done'),
            ),
          stepBody,
          if (_readOnly) Text(d.text('explain'), key: const Key('w-explain')),
          if (_tip != null) Text(_tip!, key: const Key('w-tip')),
          if (_hint != null) Text(_hint!, key: const Key('w-hint')),
          if (_solved) ...[
            const SizedBox(height: 8),
            if (_matched != null && s.goal == 'appraise') ...[
              Text(
                _matched == s.claimed
                    ? d.text('appraiseRealRight', {'name': _matched!})
                    : d.text('appraiseFakeRight', {
                        'claimed': s.claimed ?? '',
                        'name': _matched!,
                      }),
                key: const Key('w-solved'),
              ),
              Text(
                d.text('collected', {'name': _matched!}),
                key: const Key('w-collected'),
              ),
            ] else
              Text(d.text('solvedOnly'), key: const Key('w-solved')),
            Text(s.explain, key: const Key('w-reason')),
            const SizedBox(height: 8),
            LxButton.primary(
              key: const Key('w-next'),
              label: d.text('next'),
              onPressed: _next,
            ),
          ],
        ],
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: _pageTitle(d),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 't6_weigh',
        kind: FeedbackTargetKind.game,
        unit: 'u6',
      ),
      body: body,
    );
  }
}

/// 托盘天平：横梁按 [tiltDeg] 转动（正值右端下沉），右盘画出已放的砝码。
class BalancePainter extends CustomPainter {
  BalancePainter({
    required this.tiltDeg,
    required this.ink,
    required this.accent,
    required this.mark,
    required this.rightWeights,
    this.highlight = false,
  });

  final double tiltDeg;
  final Color ink, accent, mark;
  final List<double> rightWeights;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final cx = size.width / 2;
    final top = 20.0;
    final half = math.min(size.width * 0.36, 150.0);
    final a = tiltDeg * math.pi / 180;
    // 立柱
    canvas.drawLine(Offset(cx, top), Offset(cx, size.height - 8), line);
    canvas.drawLine(
      Offset(cx - 30, size.height - 8),
      Offset(cx + 30, size.height - 8),
      line,
    );
    // 横梁
    final l = Offset(cx - half * math.cos(a), top - half * math.sin(a));
    final r = Offset(cx + half * math.cos(a), top + half * math.sin(a));
    canvas.drawLine(l, r, line..strokeWidth = 4);
    // 托盘
    for (final (i, e) in [l, r].indexed) {
      final pan = Paint()
        ..color = (i == 1 && highlight) ? accent : ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      final y = e.dy + 50;
      canvas.drawLine(e, Offset(e.dx - 28, y), pan);
      canvas.drawLine(e, Offset(e.dx + 28, y), pan);
      canvas.drawLine(Offset(e.dx - 34, y), Offset(e.dx + 34, y), pan);
      if (i == 0) {
        // 宝石
        canvas.drawCircle(Offset(e.dx, y - 10), 9, Paint()..color = mark);
      } else {
        for (var k = 0; k < rightWeights.length && k < 8; k++) {
          canvas.drawRect(
            Rect.fromLTWH(e.dx - 30 + k * 8.0, y - 12, 7, 11),
            Paint()..color = accent,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(BalancePainter old) =>
      old.tiltDeg != tiltDeg ||
      old.rightWeights.length != rightWeights.length ||
      old.highlight != highlight;
}

/// 量筒：刻线、水面和（放入后的）宝石。
class CylinderPainter extends CustomPainter {
  CylinderPainter({
    required this.maxMl,
    required this.division,
    required this.waterMl,
    required this.hasItem,
    required this.ink,
    required this.accent,
    required this.mark,
  });

  final double maxMl, division, waterMl;
  final bool hasItem;
  final Color ink, accent, mark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const w = 70.0;
    final top = 8.0, bottom = size.height - 8;
    double y(double ml) => bottom - (bottom - top) * ml / maxMl;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRect(
      Rect.fromLTRB(cx - w / 2, y(waterMl), cx + w / 2, bottom),
      Paint()..color = accent.withValues(alpha: 0.35),
    );
    canvas.drawLine(Offset(cx - w / 2, top), Offset(cx - w / 2, bottom), line);
    canvas.drawLine(Offset(cx + w / 2, top), Offset(cx + w / 2, bottom), line);
    canvas.drawLine(
      Offset(cx - w / 2, bottom),
      Offset(cx + w / 2, bottom),
      line,
    );
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 1;
    // 每 10 mL 一条长刻线（不超过 20 条短刻线时画分度线）。
    final minor = (maxMl / division) <= 40 ? division : maxMl / 20;
    for (var v = 0.0; v <= maxMl + 1e-9; v += minor) {
      final long = (v / 10 - (v / 10).round()).abs() < 1e-9;
      canvas.drawLine(
        Offset(cx + w / 2, y(v)),
        Offset(cx + w / 2 - (long ? 14 : 7), y(v)),
        tick,
      );
      if (long) {
        final tp = TextPainter(
          text: TextSpan(
            text: v.round().toString(),
            style: TextStyle(fontFamily: LxTheme.fontFamily, color: ink, fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx + w / 2 + 4, y(v) - tp.height / 2));
      }
    }
    canvas.drawLine(
      Offset(cx - w / 2, y(waterMl)),
      Offset(cx + w / 2, y(waterMl)),
      Paint()
        ..color = accent
        ..strokeWidth = 2,
    );
    if (hasItem) {
      canvas.drawCircle(Offset(cx, bottom - 12), 10, Paint()..color = mark);
    }
  }

  @override
  bool shouldRepaint(CylinderPainter old) =>
      old.waterMl != waterMl || old.hasItem != hasItem;
}
