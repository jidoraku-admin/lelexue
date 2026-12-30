// 第一章「斜面测速台」：按课本「测量小车的平均速度」的实验步骤做。
// ① 金属片放斜面底端，量全程路程 s1、测全程时间 t1；
// ② 金属片移到斜面中点，量上半程路程 s2、测上半程时间 t2；
// ③ 用自己测到的数算 v1、v2，再由 s3 = s1 − s2、t3 = t1 − t2 算下半程的 v3。
// 文案来自 slopelab-ch01.json。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import 'core/physics_assets.dart';
import 'core/speed_answer.dart';
import 'feedback_entry.dart';
import 'p2_measure_bench.dart';
import 'physics_settlement.dart';

/// 全程 0.90 m、3.0 s（s = 0.1 t²）；中点 0.45 m 处约 2.1 s。
const double slopeFullM = 0.9;
const double slopeFullS = 3.0;
const double slopeHalfM = 0.45;
const double slopeHalfS = 2.1;

class P2SlopeLabLoader extends StatefulWidget {
  const P2SlopeLabLoader({super.key});

  @override
  State<P2SlopeLabLoader> createState() => _P2SlopeLabLoaderState();
}

class _P2SlopeLabLoaderState extends State<P2SlopeLabLoader> {
  Future<Map<String, String>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('slopelab-ch01.json'))
        .then(
          (s) =>
              Map<String, String>.from((jsonDecode(s) as Map)['texts'] as Map),
        );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>>(
    future: _future,
    builder: (context, s) => s.hasData
        ? P2SlopeLabPage(texts: s.data!)
        : LessonScaffold(
            subject: 'physics',
            title: '',
            phase: 1,
            onClose: () => Navigator.of(context).maybePop(),
            body: Center(
              child: s.hasError
                  ? const Text('关卡数据读取失败，请稍后再试。')
                  : const CircularProgressIndicator(),
            ),
          ),
  );
}

class P2SlopeLabPage extends StatefulWidget {
  const P2SlopeLabPage({super.key, required this.texts});
  final Map<String, String> texts;

  @override
  State<P2SlopeLabPage> createState() => _P2SlopeLabPageState();
}

class _P2SlopeLabPageState extends State<P2SlopeLabPage> {
  final _ctl = TextEditingController();
  double _stepVal = 0;
  String _stepUnit = 'm/s';
  double? _s1, _t1, _s2, _t2;
  int _ask = 0; // 0..2 三问，3 = 结束
  SpeedJudgement? _last;
  final List<bool> _results = [];

  String _t(String key, [Map<String, Object> args = const {}]) {
    var t = widget.texts[key] ?? '';
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  String _f(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  bool get _step1Done => _s1 != null;
  bool get _step2Done => _s2 != null;
  bool get _calc => _step2Done && _movedOn;
  bool _movedOn = false;

  double get _s3 => _s1! - _s2!;
  double get _t3 => double.parse((_t1! - _t2!).toStringAsFixed(1));

  double _trueV() => switch (_ask) {
    0 => _s1! / _t1!,
    1 => _s2! / _t2!,
    _ => _s3 / _t3,
  };

  void _submit() {
    final j = judgeSpeedAnswer(_ctl.text, _trueV());
    setState(() {
      _last = j;
      if (!j.needsRewrite) _results.add(j == SpeedJudgement.correct);
    });
  }

  void _nextAsk() => setState(() {
    _ask++;
    _last = null;
    _stepVal = 0;
    _ctl.clear();
  });

  // 手机上输入框偶尔点不中，这里提供点按调数值和单位的办法，结果写进同一个输入框。
  void _bump(double d) => setState(() {
    _stepVal = ((_stepVal + d).clamp(0.0, 99.0) * 100).round() / 100;
    _ctl.text = '${_stepVal.toStringAsFixed(2)} $_stepUnit';
    _last = null;
  });

  void _pickUnit(String u) => setState(() {
    _stepUnit = u;
    _ctl.text = '${_stepVal.toStringAsFixed(2)} $u';
    _last = null;
  });

  Widget _stepper() => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final d in const [-0.1, -0.01, 0.01, 0.1])
        OutlinedButton(
          key: Key('slope-step-${d > 0 ? 'p' : 'm'}${d.abs()}'),
          onPressed: () => _bump(d),
          child: Text(d > 0 ? '+${d.toString()}' : d.toString()),
        ),
      for (final u in const ['m/s', 'cm/s', 'km/h'])
        ChoiceChip(
          key: Key('slope-unit-$u'),
          label: Text(u),
          selected: _stepUnit == u,
          onSelected: (_) => _pickUnit(u),
        ),
    ],
  );

  String _fb(SpeedJudgement j) => _t(switch (j) {
    SpeedJudgement.correct => 'feedbackCorrect',
    SpeedJudgement.wrongValue => 'feedbackWrongValue',
    SpeedJudgement.wrongUnit => 'feedbackWrongUnit',
    SpeedJudgement.missingUnit => 'feedbackMissingUnit',
    SpeedJudgement.unparsable => 'feedbackUnparsable',
  });

  bool get _answered => _last != null && !_last!.needsRewrite;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LessonScaffold(
    subject: 'physics',
    title: _t('title'),
    phase: 1,
    onClose: () => Navigator.of(context).maybePop(),
    report: physicsReportButton(
      targetId: 'p2_slope_lab',
      kind: FeedbackTargetKind.game,
      unit: 'u1',
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: _ask >= 3 ? _summary() : _body(),
    ),
  );

  Widget _body() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_t('intro')),
        const SizedBox(height: 12),
        if (!_calc) ...[
          Text(
            _t(_step1Done ? 'step2' : 'step1'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_step1Done) Text(_t('movePlate')),
          const SizedBox(height: 8),
          P2MeasureBench(
            key: ValueKey(_step1Done ? 'slope-2' : 'slope-1'),
            distanceM: _step1Done ? slopeHalfM : slopeFullM,
            timeS: _step1Done ? slopeHalfS : slopeFullS,
            toleranceS: 0.3,
            trackM: slopeFullM,
            slope: true,
            text: _t,
            onMeasured: (s, t) => setState(() {
              if (_step1Done) {
                _s2 = s;
                _t2 = t;
              } else {
                _s1 = s;
                _t1 = t;
              }
            }),
          ),
          const SizedBox(height: 12),
          if (_step2Done)
            LxButton.primary(
              key: const Key('slope-to-calc'),
              onPressed: () => setState(() => _movedOn = true),
              label: _t('toCalc'),
            ),
        ] else ...[
          Text(
            _t('dataTable', {
              's1': _f(_s1!),
              't1': _t1!.toStringAsFixed(1),
              's2': _f(_s2!),
              't2': _t2!.toStringAsFixed(1),
            }),
            key: const Key('slope-data'),
          ),
          const SizedBox(height: 8),
          Text(
            _t('progress', {'n': _ask + 1, 'total': 3}),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          Text(
            _ask < 2
                ? _t(_ask == 0 ? 'ask1' : 'ask2')
                : _t('ask3', {'s3': _f(_s3), 't3': _t3.toStringAsFixed(1)}),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LxTextField(
            key: const Key('slope-answer'),
            controller: _ctl,
            hint: _t('answerHint'),
          ),
          const SizedBox(height: 8),
          _stepper(),
          const SizedBox(height: 8),
          if (_last != null)
            Text(
              _fb(_last!),
              style: TextStyle(
                color: _last == SpeedJudgement.correct
                    ? LxColors.correct
                    : LxColors.error,
              ),
            ),
          const SizedBox(height: 8),
          if (_answered)
            LxButton.primary(
              key: const Key('slope-next'),
              onPressed: _nextAsk,
              label: _t('next'),
            )
          else
            LxButton.primary(
              key: const Key('slope-confirm'),
              onPressed: _submit,
              label: _t('confirm'),
            ),
        ],
      ],
    ),
  );

  Widget _summary() => PhysicsSettlement(
    key: const Key('slope-settlement'),
    results: List.of(_results),
    summaryLine:
        '${_t('summary', {'correct': _results.where((x) => x).length, 'total': _results.length})} ${_t('afterAll')}',
    learned: [
      SettlementLearnedItem(title: _t('title'), explanation: _t('learn')),
    ],
    onNext: () => Navigator.of(context).maybePop(),
    onBackToLesson: () => Navigator.of(context).maybePop(),
  );
}
