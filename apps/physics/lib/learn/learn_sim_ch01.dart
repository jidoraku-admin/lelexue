// 第一章前三课学页互动（逐课走查 A1）：与本课知识点对应，只读，不判星、不记进度。
//  1.1 长度和时间的测量：量一量，零刻线、分度值、带单位读数；
//  1.2 运动的描述：换参照物，看同一个人是动还是静；
//  1.3 运动的快慢：时间相同比路程、路程相同比时间、都不同就算 v = s ÷ t。
import 'package:shared/widgets/lx_ui.dart' show LxTheme;
import 'package:material_ui/material_ui.dart';

/// 木块左端对准的刻线（cm）：零刻线，或故意错开的 1 cm 刻线。
const List<double> kRulerStarts = [0, 1];

/// 木块长度以 mm 为单位，分度值 1 mm。
String rulerReadout({required int lengthMm, required int startCm}) {
  // 右端刻线读数（cm）减去左端刻线读数（cm）。
  final endMm = startCm * 10 + lengthMm;
  final end = (endMm / 10).toStringAsFixed(1);
  if (startCm == 0) {
    return '木块左端对着零刻线，右端读 $end cm，木块长 $end cm。';
  }
  final len = (lengthMm / 10).toStringAsFixed(1);
  return '木块左端在 $startCm.0 cm 刻线，右端读 $end cm，'
      '木块长 $end cm − $startCm.0 cm = $len cm。';
}

class LearnRulerSim extends StatefulWidget {
  const LearnRulerSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnRulerSim> createState() => _LearnRulerSimState();
}

class _LearnRulerSimState extends State<LearnRulerSim> {
  double _len = 32; // mm
  int _start = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.hint),
        const SizedBox(height: 8),
        SizedBox(
          key: const Key('ruler-canvas'),
          height: 96,
          child: CustomPaint(
            painter: _RulerPainter(lengthMm: _len.round(), startCm: _start),
          ),
        ),
        Slider(
          key: const Key('ruler-length'),
          min: 10,
          max: 70,
          divisions: 60,
          value: _len,
          label: '${(_len / 10).toStringAsFixed(1)} cm',
          onChanged: (v) => setState(() => _len = v),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final s in kRulerStarts)
              ChoiceChip(
                key: Key('ruler-start-${s.round()}'),
                label: Text(s == 0 ? '左端对零刻线' : '左端放在 1 cm 刻线'),
                selected: _start == s.round(),
                onSelected: (_) => setState(() => _start = s.round()),
              ),
          ],
        ),
        Text(
          rulerReadout(lengthMm: _len.round(), startCm: _start),
          key: const Key('ruler-readout'),
        ),
        const Text('这把尺的分度值是 1 mm（0.1 cm），量程 0～10 cm。'),
      ],
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.lengthMm, required this.startCm});
  final int lengthMm;
  final int startCm;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 12.0;
    final w = size.width - pad * 2;
    double x(double cm) => pad + w * cm / 10.5;
    canvas.drawRect(
      Rect.fromLTRB(pad, 40, size.width - pad, size.height),
      Paint()..color = const Color(0xFFFFF3CD),
    );
    final tick = Paint()
      ..color = const Color(0xFF455A64)
      ..strokeWidth = 1;
    for (var mm = 0; mm <= 100; mm++) {
      final len = mm % 10 == 0 ? 18.0 : (mm % 5 == 0 ? 13.0 : 8.0);
      canvas.drawLine(
        Offset(x(mm / 10), 40),
        Offset(x(mm / 10), 40 + len),
        tick,
      );
    }
    for (var cm = 0; cm <= 10; cm++) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$cm',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: Color(0xFF263238),
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x(cm.toDouble()) - tp.width / 2, 62));
    }
    final left = x(startCm.toDouble());
    final right = x(startCm + lengthMm / 10);
    canvas.drawRect(
      Rect.fromLTRB(left, 8, right, 40),
      Paint()..color = const Color(0xFF8D6E63),
    );
    final edge = Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(right, 8), Offset(right, 80), edge);
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.lengthMm != lengthMm || old.startCm != startCm;
}

/// 1.1 第一屏：木块右端对着哪条刻线（左端对零刻线）。用代码画带零刻线、毫米格的尺和木块，
/// 拖滑块时木块右端跟着移动，读数与刻线严格对应（共用 [_RulerPainter]）。
String rulerReadLine(int mm) {
  final cm = (mm / 10).toStringAsFixed(1);
  return '木块右端对着 $cm cm 的刻线，读数是 $cm cm（左端对零刻线），也就是 $mm mm。';
}

class LearnRulerReadSim extends StatefulWidget {
  const LearnRulerReadSim({super.key, this.hint = ''});
  final String hint;

  @override
  State<LearnRulerReadSim> createState() => _LearnRulerReadSimState();
}

class _LearnRulerReadSimState extends State<LearnRulerReadSim> {
  double _mm = 52;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.hint.isNotEmpty) ...[
          Text(widget.hint),
          const SizedBox(height: 8),
        ],
        SizedBox(
          key: const Key('ruler-read-canvas'),
          height: 96,
          child: CustomPaint(
            painter: _RulerPainter(lengthMm: _mm.round(), startCm: 0),
          ),
        ),
        Slider(
          key: const Key('ruler-read-slider'),
          min: 0,
          max: 100,
          divisions: 100,
          value: _mm,
          label: '${(_mm / 10).toStringAsFixed(1)} cm',
          onChanged: (v) => setState(() => _mm = v),
        ),
        Text(rulerReadLine(_mm.round()), key: const Key('ruler-read-readout')),
        const Text('这把尺的零刻线在最左端，分度值是 1 mm（0.1 cm），量程 0～10 cm。'),
      ],
    );
  }
}

/// 1.2：你坐在向前行驶的列车里，选不同的参照物，看你是运动还是静止。
const List<(String, String)> kFrameChoices = [
  ('站台', '你和站台之间的距离在变，以站台为参照物，你是运动的（向前）。'),
  ('你坐的座位', '你和座位之间的位置没有变，以座位为参照物，你是静止的。'),
  ('窗外的树', '你和树之间的距离在变，以树为参照物，你是运动的（向前）。'),
  ('旁边同向、同速的列车', '你和旁边那列车之间的位置没有变，以它为参照物，你是静止的。'),
];

String frameVerdict(int i) => kFrameChoices[i].$2;

class LearnFrameSim extends StatefulWidget {
  const LearnFrameSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnFrameSim> createState() => _LearnFrameSimState();
}

class _LearnFrameSimState extends State<LearnFrameSim> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.hint),
        const SizedBox(height: 4),
        const Text('情景：你坐在一列向前行驶的列车里。选一个参照物：'),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < kFrameChoices.length; i++)
              ChoiceChip(
                key: Key('frame-ref-$i'),
                label: Text(kFrameChoices[i].$1),
                selected: _i == i,
                onSelected: (_) => setState(() => _i = i),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '以「${kFrameChoices[_i].$1}」为参照物：${frameVerdict(_i)}',
          key: const Key('frame-readout'),
        ),
        const Text('同一个人，参照物不同，结论可以不同：运动和静止是相对的。'),
      ],
    );
  }
}

/// 1.3：两辆车比快慢。(路程 m, 时间 s) 红车、蓝车。
const List<(String, (int, int), (int, int))> kSpeedCases = [
  ('时间相同（都是 10 s）', (60, 10), (40, 10)),
  ('路程相同（都是 100 m）', (100, 20), (100, 25)),
  ('路程、时间都不同', (90, 15), (100, 20)),
];

double carSpeed((int, int) st) => st.$1 / st.$2;

String speedCaseVerdict(int i) {
  final c = kSpeedCases[i];
  final r = carSpeed(c.$2);
  final b = carSpeed(c.$3);
  final how = i == 0
      ? '时间相同，路程长的快。'
      : i == 1
      ? '路程相同，用时短的快。'
      : '路程、时间都不同，要比 v = s ÷ t。';
  final who = r == b ? '一样快' : (r > b ? '红车快' : '蓝车快');
  return '红车 v = ${c.$2.$1} m ÷ ${c.$2.$2} s = ${_f(r)} m/s；'
      '蓝车 v = ${c.$3.$1} m ÷ ${c.$3.$2} s = ${_f(b)} m/s。$who（$how）';
}

String _f(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

class LearnSpeedCompareSim extends StatefulWidget {
  const LearnSpeedCompareSim({super.key, required this.hint});
  final String hint;

  @override
  State<LearnSpeedCompareSim> createState() => _LearnSpeedCompareSimState();
}

class _LearnSpeedCompareSimState extends State<LearnSpeedCompareSim> {
  int _i = 0;
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final c = kSpeedCases[_i];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.hint),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < kSpeedCases.length; i++)
              ChoiceChip(
                key: Key('speed-case-$i'),
                label: Text(kSpeedCases[i].$1),
                selected: _i == i,
                onSelected: (_) => setState(() {
                  _i = i;
                  _shown = false;
                }),
              ),
          ],
        ),
        Text('红车：${c.$2.$1} m，用时 ${c.$2.$2} s　蓝车：${c.$3.$1} m，用时 ${c.$3.$2} s'),
        const SizedBox(height: 4),
        const Text('先猜哪辆车快，再点「看结果」：'),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            key: const Key('speed-show'),
            onPressed: () => setState(() => _shown = true),
            child: const Text('看结果'),
          ),
        ),
        if (_shown) Text(speedCaseVerdict(_i), key: const Key('speed-readout')),
      ],
    );
  }
}
