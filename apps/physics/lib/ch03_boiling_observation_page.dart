// 第三章第 3 节「汽化和液化」观测关页面（PH-304）：先预测，再逐分钟对照沸腾曲线。
// 仅界面模拟；视觉健康（0043）：曲线逐点平滑绘制，无闪烁，平台段用文字与虚线标注。
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';

import 'ch03_boiling_observation.dart';

class Ch03BoilingObservationPage extends StatefulWidget {
  const Ch03BoilingObservationPage({super.key, this.observation});

  /// 测试可直接注入；为空则读取 assets/data/ch03-boiling-observation.json。
  final BoilingObservation? observation;

  @override
  State<Ch03BoilingObservationPage> createState() =>
      _Ch03BoilingObservationPageState();
}

class _Ch03BoilingObservationPageState
    extends State<Ch03BoilingObservationPage> {
  BoilingObservation? _obs;
  Object? _error;
  BoilingPrediction? _prediction;
  int _minute = 0;
  bool _compared = false;
  final Map<int, int> _answers = {};

  @override
  void initState() {
    super.initState();
    _obs = widget.observation;
    if (_obs == null) {
      loadPhysicsString(physicsData('ch03-boiling-observation.json'))
          .then((s) {
            if (mounted) setState(() => _obs = BoilingObservation.parse(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  bool get _predicted => _prediction != null;

  void _predict(BoilingPrediction p) {
    if (_predicted) return;
    setState(() => _prediction = p);
  }

  void _next(BoilingObservation obs) {
    if (_minute >= obs.points.length - 1 || _compared) return;
    setState(() => _minute++);
  }

  @override
  Widget build(BuildContext context) {
    final obs = _obs;
    return Scaffold(
      appBar: AppBar(
        title: Text('${PhysicsCatalog.current.unit(3).title} · 沸腾（观测）'),
      ),
      body: _error != null
          ? const Center(child: Text('关卡数据读取失败，请稍后再试。'))
          : obs == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, obs),
    );
  }

  Widget _body(BuildContext context, BoilingObservation obs) {
    final boiling = obs.isBoilingAt(_minute);
    // 至少看完沸腾后的一个点才可对照。
    final canCompare = _predicted && !_compared && obs.isBoilingAt(_minute);
    // 对照后的小题：沸点判读（由数据推出）+ 数据文件中的小题。
    final bp = obs.boilingPointQuestion();
    final quiz = <BoilingQuestion>[
      BoilingQuestion(
        id: 'boil-q2',
        prompt: '从曲线读出，水的沸点是？',
        options: bp.options,
        correctIndex: bp.correctIndex,
      ),
      ...obs.questions,
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(obs.prompt),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final p in BoilingPrediction.values)
              OutlinedButton(
                key: Key('boil-predict-${p.name}'),
                onPressed: _predicted ? null : () => _predict(p),
                child: Text(p.label),
              ),
          ],
        ),
        if (_predicted) ...[
          const SizedBox(height: 12),
          Text('你的预测：${_prediction!.label}。'),
          const SizedBox(height: 4),
          Text(
            obs.isPredictionCorrect(_prediction!)
                ? '回答正确。灯灯：「先想一想，再看结果，这样记得更牢。」'
                : '灯灯：「别急，往下看曲线，水烧开以后温度在做什么？」',
          ),
          const SizedBox(height: 24),
          Text('第 $_minute 分钟：${obs.points[_minute].temp.round()} ℃'),
          Text(boiling ? obs.bubbleBoiling : obs.bubbleBefore),
          if (boiling) const Text('温度不变（沸点平台，虚线标注）'),
          const SizedBox(height: 8),
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('boil-curve'),
              painter: _CurvePainter(
                obs.revealedPoints(_minute),
                total: obs.points.length,
                minTemp: obs.points.first.temp,
                maxTemp: obs.points.last.temp,
                plateauStart: obs.plateauStart,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('boil-next'),
            onPressed: (_minute < obs.points.length - 1 && !_compared)
                ? () => _next(obs)
                : null,
            child: const Text('前进 1 分钟'),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            key: const Key('boil-compare'),
            onPressed: canCompare
                ? () => setState(() => _compared = true)
                : null,
            child: const Text('对照预测'),
          ),
        ],
        if (_compared) ...[
          const SizedBox(height: 12),
          Text(obs.conclusion(_prediction!)),
          Text(obs.pressureHint),
          const SizedBox(height: 16),
          const Text('再来几道小题：'),
          for (var qi = 0; qi < quiz.length; qi++) _quiz(qi, quiz[qi]),
        ],
      ],
    );
  }

  Widget _quiz(int qi, BoilingQuestion q) {
    final chosen = _answers[qi];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${qi + 1}. ${q.prompt}'),
          for (var oi = 0; oi < q.options.length; oi++)
            TextButton(
              key: Key('boil-q$qi-o$oi'),
              onPressed: chosen != null && q.judge(chosen)
                  ? null
                  : () => setState(() => _answers[qi] = oi),
              child: Text(q.options[oi]),
            ),
          if (chosen != null)
            Text(q.judge(chosen) ? '答对了。' : '再想想：沸腾需要持续吸热，曲线上温度不再变化。可以再选一次。'),
        ],
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(
    this.points, {
    required this.total,
    required this.minTemp,
    required this.maxTemp,
    required this.plateauStart,
    required this.color,
  });

  final List<BoilingPoint> points;
  final int total;
  final double minTemp;
  final double maxTemp;
  final int? plateauStart;
  final Color color;

  Offset _at(Size size, BoilingPoint p) {
    final x = size.width * p.minute / (total - 1);
    final span = (maxTemp - minTemp) == 0 ? 1 : (maxTemp - minTemp);
    final y = size.height - 8 - (size.height - 16) * (p.temp - minTemp) / span;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      axis,
    );
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final o = _at(size, points[i]);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // 平台段用虚线叠加标注，不只依赖颜色。
    final s = plateauStart;
    if (s != null && points.length - 1 > s) {
      final a = _at(size, points[s]);
      final b = _at(size, points.last);
      const dash = 6.0;
      var x = a.dx;
      while (x < b.dx) {
        canvas.drawLine(
          Offset(x, a.dy - 6),
          Offset((x + dash).clamp(0, b.dx), a.dy - 6),
          axis..strokeWidth = 2,
        );
        x += dash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.points.length != points.length || old.color != color;
}
