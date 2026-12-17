// 第二章第 2 节「声音的特性」观测关页面（PH-202）：先预测，再调节档位对照示意波形。
// 题目由 assets/data/ch02-pitch-observation.json 提供，逐题进行，答案由数据推出。
// 视觉健康（0043）：波形静态绘制，无闪烁；结论以文字给出，不依赖单一颜色。
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import 'ch02_pitch_observation.dart';
import 'story/echo_story.dart';
import 'story/race_story.dart' show StorySegment;
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';

class Ch02PitchObservationPage extends StatefulWidget {
  const Ch02PitchObservationPage({super.key, this.scenarios});

  /// 测试可直接注入；为空则读取 assets/data/ch02-pitch-observation.json。
  final List<PitchScenario>? scenarios;

  @override
  State<Ch02PitchObservationPage> createState() =>
      _Ch02PitchObservationPageState();
}

class _Ch02PitchObservationPageState extends State<Ch02PitchObservationPage> {
  List<PitchScenario>? _scenarios;
  Object? _error;
  int _index = 0;
  int _correct = 0;
  PitchPrediction? _prediction;
  int _level = 0;
  final Set<int> _touchedLevels = {};
  bool _compared = false;

  @override
  void initState() {
    super.initState();
    _scenarios = widget.scenarios;
    if (_scenarios == null) {
      loadPhysicsString('assets/data/ch02-pitch-observation.json')
          .then((s) {
            if (mounted) {
              setState(() {
                _scenarios = parsePitchScenarios(s);
                _level = _scenarios!.first.minLevel;
              });
            }
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    } else {
      _level = _scenarios!.first.minLevel;
    }
  }

  bool get _predicted => _prediction != null;

  void _predict(PitchPrediction p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _setLevel(double v) {
    setState(() {
      _level = v.round();
      _touchedLevels.add(_level);
    });
  }

  // 规则 2：至少调节 2 个不同档位后才可对照。
  bool get _canCompare => _touchedLevels.length >= 2 && !_compared;

  void _compare(PitchScenario s) {
    if (!_canCompare) return;
    setState(() {
      _compared = true;
      if (s.isPredictionCorrect(_prediction!)) _correct++;
    });
  }

  void _next(List<PitchScenario> all) {
    setState(() {
      _index++;
      _prediction = null;
      _compared = false;
      _touchedLevels.clear();
      if (_index < all.length) _level = all[_index].minLevel;
    });
  }

  String _feedback(PitchScenario s, PitchPrediction p) =>
      s.isPredictionCorrect(p)
      ? '回答正确。灯灯：「先想一想，再看结果，这样记得更牢。」'
      : '灯灯：「别急，调一调档位，看看波形有什么变化。」${s.followUp}';

  // 回声山谷第 2 段（PH-206，前置于音调观测）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openStory() async {
    final List<StorySegment> story;
    try {
      story = await loadEchoStory();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('故事数据读取失败，请稍后再试。')),
      );
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [story[1]],
            service: echoServiceFor(),
            animationKey: echoAnimationKey,
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _scenarios;
    return Scaffold(
      appBar: AppBar(
        title: const Text('第二章 声现象 · 音调（观测）'),
        actions: [
          TextButton(
            key: const Key('echo-story-open'),
            onPressed: _openStory,
            child: const Text('看回声故事'),
          ),
        ],
      ),
      body: _error != null
          ? const Center(child: Text('关卡数据读取失败，请稍后再试。'))
          : all == null
          ? const Center(child: CircularProgressIndicator())
          : _index >= all.length
          ? _summary(all)
          : _body(context, all),
    );
  }

  Widget _summary(List<PitchScenario> all) {
    final good = _correct * 5 >= all.length * 4;
    final tail = good ? '灯灯：「预测很准，继续保持。」' : '灯灯：「再来一次，对照波形多想想为什么。」';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text('观测完成：$_correct / ${all.length} 题预测正确。$tail'),
      ),
    );
  }

  Widget _body(BuildContext context, List<PitchScenario> all) {
    final s = all[_index];
    final cycles = s.cyclesForLevel(_level);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const RestReminderBanner(),
        Text('第 ${_index + 1} / ${all.length} 题'),
        const SizedBox(height: 8),
        Text(s.prompt),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final p in PitchPrediction.values)
              OutlinedButton(
                key: Key('pitch-predict-${p.name}'),
                onPressed: _predicted ? null : () => _predict(p),
                child: Text(p.label),
              ),
          ],
        ),
        if (_prediction != null) ...[
          const SizedBox(height: 12),
          Text('你的预测：${_prediction!.label}。'),
          const SizedBox(height: 4),
          Text(_feedback(s, _prediction!)),
        ],
        if (_predicted) ...[
          const SizedBox(height: 24),
          const Text('现在调节档位（至少看两个不同档位），观察波形的疏密。'),
          Slider(
            key: const Key('pitch-slider'),
            min: s.minLevel.toDouble(),
            max: s.maxLevel.toDouble(),
            divisions: s.maxLevel - s.minLevel,
            value: _level.toDouble(),
            label: '第 $_level 档',
            onChanged: _compared ? null : _setLevel,
          ),
          Text('${s.conditionLabel}：第 $_level 档（同一时间内振动 $cycles 次，示意）'),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('pitch-wave'),
              painter: _WavePainter(
                wavePoints(cycles: cycles),
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            key: const Key('pitch-compare'),
            onPressed: _canCompare ? () => _compare(s) : null,
            child: const Text('对照预测'),
          ),
          if (_compared) ...[
            const SizedBox(height: 12),
            Text(s.conclusion(_prediction!)),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('pitch-next'),
              onPressed: () => _next(all),
              child: Text(_index + 1 < all.length ? '下一题' : '完成'),
            ),
          ],
        ],
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.points, {required this.color});

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final axis = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), axis);

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = mid - points[i] * (size.height / 2 - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.points != points || old.color != color;
}
