// 第四章第 5 课「色散与色光调色台」（PH-IN-111，换掉原来重复的光路台入口）：
// 先把三棱镜放进阳光看彩色光带，再开关红、绿、蓝三盏灯调出指定颜色的光。
// 数据来自 colorbench-ch04.json；不计时，答错不扣分，可随便试。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import '../core/physics_assets.dart';
import '../feedback_entry.dart';
import '../physics_settlement.dart';

class ColorTask {
  const ColorTask(this.kind, this.prompt, this.why, this.target);
  final String kind; // prism | mix
  final String prompt;
  final String why;
  final Set<String> target;
}

class ColorBenchData {
  ColorBenchData._(this.title, this.intro, this.texts, this.tasks, this.learn);

  final String title;
  final String intro;
  final Map<String, dynamic> texts;
  final List<ColorTask> tasks;
  final String learn;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key] as String;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  String lampName(String id) => (texts['lampNames'] as Map)[id] as String;

  factory ColorBenchData.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final tasks = <ColorTask>[];
    for (final t in (j['tasks'] as List).cast<Map<String, dynamic>>()) {
      final target = {for (final x in (t['target'] as List? ?? const [])) x as String};
      if (!target.every(const {'r', 'g', 'b'}.contains)) {
        throw FormatException('未知色光：${t['prompt']}');
      }
      if (t['kind'] == 'mix' && target.isEmpty) {
        throw FormatException('调色题没有目标：${t['prompt']}');
      }
      tasks.add(ColorTask(t['kind'] as String, t['prompt'] as String, t['why'] as String, target));
    }
    return ColorBenchData._(j['title'] as String, j['intro'] as String,
        j['texts'] as Map<String, dynamic>, tasks, j['learn'] as String);
  }
}

class ColorBenchLoader extends StatefulWidget {
  const ColorBenchLoader({super.key});

  @override
  State<ColorBenchLoader> createState() => _ColorBenchLoaderState();
}

class _ColorBenchLoaderState extends State<ColorBenchLoader> {
  Future<ColorBenchData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= DefaultAssetBundle.of(context)
        .loadString(physicsData('colorbench-ch04.json'))
        .then(ColorBenchData.parse);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ColorBenchData>(
    future: _future,
    builder: (context, s) => s.hasData
        ? ColorBenchPage(data: s.data!)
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

class ColorBenchPage extends StatefulWidget {
  const ColorBenchPage({super.key, required this.data});
  final ColorBenchData data;

  @override
  State<ColorBenchPage> createState() => _ColorBenchPageState();
}

class _ColorBenchPageState extends State<ColorBenchPage> {
  int _i = 0;
  bool _prism = false;
  final Set<String> _on = {};
  bool _solved = false;
  bool _wrongOnce = false;
  String? _msg;
  final List<bool> _first = [];

  ColorBenchData get _d => widget.data;
  bool get _finished => _i >= _d.tasks.length;

  void _check() {
    final t = _d.tasks[_i];
    final ok = t.kind == 'prism'
        ? _prism
        : (_on.length == t.target.length && _on.containsAll(t.target));
    setState(() {
      if (ok) {
        _solved = true;
        _first.add(!_wrongOnce);
        _msg = t.why;
      } else {
        _wrongOnce = true;
        _msg = t.kind == 'prism'
            ? _d.text('need', {'hint': _d.text('hintPrism')})
            : '${_d.text('wrongMix')}屏幕上现在是${_mixName()}。${_d.text('retry')}';
      }
    });
  }

  String _mixName() {
    final k = (['r', 'g', 'b'].where(_on.contains)).join();
    return switch (k) {
      'r' => '红光',
      'g' => '绿光',
      'b' => '蓝光',
      'rg' => '黄色光',
      'rb' => '品红色光',
      'gb' => '青色光',
      'rgb' => '白光',
      _ => '黑的（没有开灯）',
    };
  }

  void _next() => setState(() {
    _i++;
    _solved = false;
    _wrongOnce = false;
    _msg = null;
    _on.clear();
  });

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _d.title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_color_bench',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: _finished ? _summary() : _play(),
    );
  }

  Widget _summary() => PhysicsSettlement(
    key: const Key('colorbench-settlement'),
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
    final prismTask = t.kind == 'prism';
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
        Container(
          key: const Key('colorbench-stage'),
          height: 190,
          decoration: BoxDecoration(
            color: const Color(0xFF10223A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomPaint(
            painter: prismTask
                ? PrismPainter(_prism, _d.text('sun'), _d.text('screen'))
                : MixPainter(_on),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 10),
        if (prismTask)
          GestureDetector(
            key: const Key('colorbench-prism'),
            onTap: _solved
                ? null
                : () => setState(() {
                    _prism = !_prism;
                    _msg = null;
                  }),
            child: _chip(_prism ? _d.text('prismOn') : _d.text('prismOff'), _prism),
          )
        else ...[
          Text(_d.text('lamps')),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            children: [
              for (final id in const ['r', 'g', 'b'])
                GestureDetector(
                  key: Key('colorbench-lamp-$id'),
                  onTap: _solved
                      ? null
                      : () => setState(() {
                          _on.contains(id) ? _on.remove(id) : _on.add(id);
                          _msg = null;
                        }),
                  child: _chip(_d.lampName(id), _on.contains(id)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_msg != null)
          Text(
            _msg!,
            key: const Key('colorbench-feedback'),
            style: TextStyle(
              color: _solved ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
            ),
          ),
        const SizedBox(height: 8),
        if (!_solved)
          LxButton.primary(
            key: const Key('colorbench-check'),
            onPressed: _check,
            label: _d.text('check'),
          )
        else
          LxButton.primary(
            key: const Key('colorbench-next'),
            onPressed: _next,
            label: _d.text('next'),
          ),
      ],
    );
  }

  Widget _chip(String label, bool on) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: on ? const Color(0xFFFFF3CD) : const Color(0xFFE3F2FD),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: on ? const Color(0xFF2962FF) : const Color(0xFF90A4AE),
        width: on ? 3 : 1.5,
      ),
    ),
    child: Text(label),
  );
}

/// 阳光 → （三棱镜）→ 白屏。放入三棱镜后光带按红到紫散开。
class PrismPainter extends CustomPainter {
  PrismPainter(this.prism, this.sunLabel, this.screenLabel);
  final bool prism;
  final String sunLabel;
  final String screenLabel;

  static const bands = [
    Color(0xFFE53935),
    Color(0xFFFF9800),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
    Color(0xFF3949AB),
    Color(0xFF8E24AA),
  ];

  void _text(Canvas c, String s, Offset at) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: LxTheme.fontFamily, color: Colors.white70, fontSize: 11)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, 0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, cy = h / 2;
    final px = w * 0.38, sx = w * 0.9;
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = 4;
    canvas.drawLine(Offset(w * 0.05, cy), Offset(prism ? px : sx, cy), white);
    _text(canvas, sunLabel, Offset(w * 0.1, cy + 10));
    canvas.drawRect(Rect.fromLTRB(sx - 3, 12, sx + 3, h - 12), Paint()..color = Colors.white);
    _text(canvas, screenLabel, Offset(sx, h - 12));
    if (!prism) return;
    final tri = Path()
      ..moveTo(px - 24, cy + 30)
      ..lineTo(px + 24, cy + 30)
      ..lineTo(px, cy - 34)
      ..close();
    canvas.drawPath(tri, Paint()..color = const Color(0xAA90CAF9));
    canvas.drawPath(
      tri,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // 七色光带：红偏折最小在上，紫偏折最大在下。
    for (var k = 0; k < bands.length; k++) {
      final y = cy + 4 + k * 12.0;
      canvas.drawLine(
        Offset(px + 20, cy),
        Offset(sx - 4, y),
        Paint()
          ..color = bands[k]
          ..strokeWidth = 5,
      );
    }
  }

  @override
  bool shouldRepaint(PrismPainter old) => old.prism != prism;
}

/// 三个色光圆斑叠加（加色混合）：红 + 绿 = 黄，红 + 蓝 = 品红，红 + 绿 + 蓝 = 白。
class MixPainter extends CustomPainter {
  MixPainter(Set<String> on) : on = Set.of(on);
  final Set<String> on;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height * 0.28;
    final spots = {
      'r': (c + Offset(0, -r * 0.55), const Color(0xFFFF0000)),
      'g': (c + Offset(-r * 0.6, r * 0.45), const Color(0xFF00FF00)),
      'b': (c + Offset(r * 0.6, r * 0.45), const Color(0xFF0000FF)),
    };
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final e in spots.entries) {
      if (!on.contains(e.key)) continue;
      canvas.drawCircle(e.value.$1, r, Paint()
        ..color = e.value.$2
        ..blendMode = BlendMode.plus);
    }
    canvas.restore();
    if (on.isEmpty) {
      canvas.drawCircle(c, r, Paint()
        ..color = const Color(0x44FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(MixPainter old) => old.on.length != on.length || !old.on.containsAll(on);
}
