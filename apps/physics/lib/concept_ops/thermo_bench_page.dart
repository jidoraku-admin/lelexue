// 第三章概念关「温度计小实验」（PH-IN-110）：拖动滑块改变杯中水温，亲眼看液柱升降，
// 再完成「调到 0 ℃ / 100 ℃ / -5 ℃ / 37 ℃」和「正确放法」几步。数据来自 thermobench-ch03.json。
// 不计时，答错不扣分，可随便调。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';

class ThermoTask {
  const ThermoTask({
    required this.kind,
    required this.prompt,
    required this.why,
    this.lo = 0,
    this.hi = 0,
    this.answer,
    this.tip = '',
    this.positions = const {},
    this.hints = const {},
  });

  /// `temp`：调水温到 [lo, hi]；`pos`：选正确放法。
  final String kind;
  final String prompt;
  final String why;

  /// 调不到目标时补一句原因（比如冰水混合物是 0 ℃）。
  final String tip;
  final int lo;
  final int hi;
  final String? answer;
  final Map<String, String> positions;
  final Map<String, String> hints;
}

class ThermoBenchData {
  ThermoBenchData._(
    this.title,
    this.intro,
    this.min,
    this.max,
    this.texts,
    this.tasks,
    this.learn,
  );

  final String title;
  final String intro;
  final int min;
  final int max;
  final Map<String, dynamic> texts;
  final List<ThermoTask> tasks;
  final String learn;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key] as String;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  factory ThermoBenchData.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final min = (j['min'] as num).toInt(), max = (j['max'] as num).toInt();
    final tasks = <ThermoTask>[];
    for (final t in (j['tasks'] as List).cast<Map<String, dynamic>>()) {
      final kind = t['kind'] as String;
      if (kind == 'temp') {
        final lo = (t['lo'] as num).toInt(), hi = (t['hi'] as num).toInt();
        if (lo > hi || lo < min || hi > max) {
          throw FormatException('温度范围超出量程：${t['prompt']}');
        }
        tasks.add(
          ThermoTask(
            kind: kind,
            prompt: t['prompt'] as String,
            why: t['why'] as String,
            lo: lo,
            hi: hi,
            tip: (t['tip'] as String?) ?? '',
          ),
        );
      } else {
        final pos = {
          for (final p in (t['positions'] as List).cast<Map<String, dynamic>>())
            p['id'] as String: p['label'] as String,
        };
        final hints = {
          for (final p in (t['positions'] as List).cast<Map<String, dynamic>>())
            if (p['hint'] != null) p['id'] as String: p['hint'] as String,
        };
        if (!pos.containsKey(t['answer'])) {
          throw const FormatException('放法答案不在选项里');
        }
        tasks.add(
          ThermoTask(
            kind: kind,
            prompt: t['prompt'] as String,
            why: t['why'] as String,
            answer: t['answer'] as String,
            positions: pos,
            hints: hints,
          ),
        );
      }
    }
    return ThermoBenchData._(
      j['title'] as String,
      j['intro'] as String,
      min,
      max,
      j['texts'] as Map<String, dynamic>,
      tasks,
      j['learn'] as String,
    );
  }
}

class ThermoBenchLoader extends StatefulWidget {
  const ThermoBenchLoader({super.key});

  @override
  State<ThermoBenchLoader> createState() => _ThermoBenchLoaderState();
}

class _ThermoBenchLoaderState extends State<ThermoBenchLoader> {
  Future<ThermoBenchData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('thermobench-ch03.json'))
        .then(ThermoBenchData.parse);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ThermoBenchData>(
    future: _future,
    builder: (context, s) => s.hasData
        ? ThermoBenchPage(data: s.data!)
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

class ThermoBenchPage extends StatefulWidget {
  const ThermoBenchPage({super.key, required this.data});
  final ThermoBenchData data;

  @override
  State<ThermoBenchPage> createState() => _ThermoBenchPageState();
}

class _ThermoBenchPageState extends State<ThermoBenchPage> {
  int _i = 0;
  late int _temp = 20;
  String? _pos;
  bool _solved = false;
  bool _wrongOnce = false;
  String? _msg;
  final List<bool> _first = [];

  ThermoBenchData get _d => widget.data;
  bool get _finished => _i >= _d.tasks.length;

  void _check() {
    final t = _d.tasks[_i];
    final bool ok;
    String? hint;
    if (t.kind == 'temp') {
      ok = _temp >= t.lo && _temp <= t.hi;
      if (!ok) {
        hint =
            '${_d.text('now', {'t': _temp})}${_temp < t.lo ? _d.text('high') : _d.text('low')}${t.tip}';
      }
    } else {
      if (_pos == null) return;
      ok = _pos == t.answer;
      if (!ok) hint = t.hints[_pos] ?? _d.text('wrongPos');
    }
    setState(() {
      if (ok) {
        _solved = true;
        _first.add(!_wrongOnce);
        _msg = t.why;
      } else {
        _wrongOnce = true;
        _msg = '$hint${_d.text('retry')}';
      }
    });
  }

  void _next() => setState(() {
    _i++;
    _solved = false;
    _wrongOnce = false;
    _msg = null;
    _pos = null;
  });

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_temperature',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: _finished ? _summary() : _play(),
    );
  }

  Widget _summary() => PhysicsSettlement(
    key: const Key('thermo-settlement'),
    results: List.of(_first),
    summaryLine: _d.text('summary', {
      'correct': _first.where((x) => x).length,
      'total': _first.length,
    }),
    learned: [SettlementLearnedItem(title: _d.title, explanation: _d.learn)],
    onNext: () => Navigator.of(context).maybePop(),
    onBackToLesson: () => Navigator.of(context).maybePop(),
  );

  Widget _play() {
    final t = _d.tasks[_i];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _d.text('progress', {'n': _i + 1, 'total': _d.tasks.length}),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (_i == 0) ...[const SizedBox(height: 4), Text(_d.intro)],
        const SizedBox(height: 8),
        Text(t.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (t.kind == 'temp') ..._tempControls() else ..._posControls(t),
        const SizedBox(height: 12),
        if (_msg != null)
          Text(
            _msg!,
            key: const Key('thermo-feedback'),
            style: TextStyle(
              color: _solved
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFC62828),
            ),
          ),
        const SizedBox(height: 8),
        if (!_solved)
          LxButton.primary(
            key: const Key('thermo-check'),
            onPressed: (t.kind == 'pos' && _pos == null) ? null : _check,
            label: _d.text('check'),
          )
        else
          LxButton.primary(
            key: const Key('thermo-next'),
            onPressed: _next,
            label: _d.text('next'),
          ),
      ],
    );
  }

  List<Widget> _tempControls() => [
    SizedBox(
      height: 230,
      child: Row(
        children: [
          Expanded(
            child: CustomPaint(
              key: const Key('thermo-gauge'),
              painter: ThermometerPainter(
                temp: _temp,
                min: _d.min,
                max: _d.max,
                depth: 'mid',
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
    Text(_d.text('water', {'t': _temp}), key: const Key('thermo-water')),
    Slider(
      key: const Key('thermo-slider'),
      min: _d.min.toDouble(),
      max: _d.max.toDouble(),
      divisions: _d.max - _d.min,
      value: _temp.toDouble(),
      label: '$_temp ℃',
      onChanged: _solved ? null : (v) => setState(() => _temp = v.round()),
    ),
    // 手机上滑块每度只有两三个像素，拖不准：加每次一度的微调按钮。
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const Key('thermo-minus'),
          tooltip: '降低 1 ℃',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: _solved || _temp <= _d.min
              ? null
              : () => setState(() => _temp--),
        ),
        const SizedBox(width: 24),
        IconButton(
          key: const Key('thermo-plus'),
          tooltip: '升高 1 ℃',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: _solved || _temp >= _d.max
              ? null
              : () => setState(() => _temp++),
        ),
      ],
    ),
  ];

  List<Widget> _posControls(ThermoTask t) => [
    Text(_d.text('posTitle')),
    const SizedBox(height: 8),
    Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final e in t.positions.entries)
          GestureDetector(
            key: Key('thermo-pos-${e.key}'),
            onTap: _solved ? null : () => setState(() => _pos = e.key),
            child: Container(
              width: 104,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _pos == e.key
                    ? const Color(0xFFFFF3CD)
                    : const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _pos == e.key
                      ? const Color(0xFF2962FF)
                      : const Color(0xFF90A4AE),
                  width: _pos == e.key ? 3 : 1.5,
                ),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 110,
                    width: 80,
                    child: CustomPaint(painter: CupPainter(e.key)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  ];
}

/// 温度计：玻璃管里的红色液柱高度与温度成正比，左侧画刻度（每 10 ℃ 一格，0 ℃ 和 100 ℃ 标数字）。
class ThermometerPainter extends CustomPainter {
  ThermometerPainter({
    required this.temp,
    required this.min,
    required this.max,
    required this.depth,
  });

  final int temp;
  final int min;
  final int max;
  final String depth;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const bulbR = 16.0;
    final bulbC = Offset(cx, size.height - bulbR - 2);
    final top = 8.0;
    final bottom = bulbC.dy - bulbR + 2;
    double yOf(num t) => bottom - (t - min) / (max - min) * (bottom - top);
    final tube = RRect.fromLTRBR(
      cx - 7,
      top - 4,
      cx + 7,
      bottom + 6,
      const Radius.circular(7),
    );
    canvas.drawRRect(tube, Paint()..color = const Color(0xFFEEF3F8));
    canvas.drawRRect(
      tube,
      Paint()
        ..color = const Color(0xFF607D8B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final red = Paint()..color = const Color(0xFFE53935);
    canvas.drawCircle(bulbC, bulbR, red);
    canvas.drawRect(
      Rect.fromLTRB(cx - 3.5, yOf(temp), cx + 3.5, bulbC.dy),
      red,
    );
    final tick = Paint()
      ..color = const Color(0xFF455A64)
      ..strokeWidth = 1.2;
    for (var t = (min / 10).ceil() * 10; t <= max; t += 10) {
      final y = yOf(t);
      final major = t == 0 || t == 100;
      canvas.drawLine(
        Offset(cx - 7 - (major ? 12 : 7), y),
        Offset(cx - 9, y),
        tick,
      );
      if (t % 20 == 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '$t',
            style: TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF000000),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - 22 - tp.width, y - tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(ThermometerPainter old) => old.temp != temp;
}

/// 小烧杯加温度计的三种放法示意：露在水面外 / 浸没不碰底 / 紧贴杯底。
class CupPainter extends CustomPainter {
  CupPainter(this.pos);
  final String pos;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cup = Rect.fromLTRB(w * 0.12, h * 0.22, w * 0.88, h * 0.95);
    canvas.drawRect(
      Rect.fromLTRB(cup.left + 1, h * 0.45, cup.right - 1, cup.bottom - 1),
      Paint()..color = const Color(0xFF90CAF9),
    );
    canvas.drawRect(
      cup,
      Paint()
        ..color = const Color(0xFF455A64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // 温度计：管 + 玻璃泡。
    final bulbY = switch (pos) {
      'top' => h * 0.32,
      'bottom' => cup.bottom - 8,
      _ => h * 0.7,
    };
    final x = w * 0.5;
    canvas.drawLine(
      Offset(x, 2),
      Offset(x, bulbY),
      Paint()
        ..color = const Color(0xFF607D8B)
        ..strokeWidth = 5,
    );
    canvas.drawCircle(
      Offset(x, bulbY),
      7,
      Paint()..color = const Color(0xFFE53935),
    );
  }

  @override
  bool shouldRepaint(CupPainter old) => old.pos != pos;
}
