// 第四章「平面镜成像」观测关整关流程（PH-404）：预测并对照，再答 5 道小题，结算 2★。
import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'ch04_mirror_image_observation.dart';
import 'ch04_mirror_image_observation_page.dart';

class Ch04MirrorImageSeriesPage extends StatefulWidget {
  const Ch04MirrorImageSeriesPage({super.key, this.source, this.loader});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 测试可注入读取函数（用于模拟读取失败）；为空则读取资源文件。
  final Future<String> Function()? loader;

  @override
  State<Ch04MirrorImageSeriesPage> createState() =>
      _Ch04MirrorImageSeriesPageState();
}

class _Ch04MirrorImageSeriesPageState extends State<Ch04MirrorImageSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(4).lessons[2].title;

  /// 数据读不到时取不到 texts，使用这条兜底提示。
  static const _loadFailedFallback = '关卡数据读取失败，请稍后再试。';
  MirrorData? _data;
  Object? _error;
  bool _observed = false;
  bool _predictionOk = false;
  bool _inQuiz = false;
  int _q = 0;
  int _correct = 0;
  int? _picked;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseMirrorData(widget.source!);
    } else {
      (widget.loader?.call() ??
              loadPhysicsString(
                physicsData('ch04-observation-mirror-image.json'),
              ))
          .then((s) {
            if (!mounted) return;
            try {
              setState(() => _data = parseMirrorData(s));
            } catch (e) {
              setState(() => _error = e);
            }
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = PhysicsCatalog.current.unit(4).lessons[2].title;
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text(_loadFailedFallback)),
      );
    }
    final d = _data;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (!_inQuiz) {
      return Column(
        children: [
          Expanded(
            child: Ch04MirrorImageObservationPage(
              data: d,
              onCompared: (ok) => setState(() {
                _predictionOk = ok;
                _observed = true;
              }),
            ),
          ),
          if (_observed)
            Material(
              child: ElevatedButton(
                key: const Key('mirror-series-start'),
                onPressed: () => setState(() => _inQuiz = true),
                child: Text(d.text('startQuiz')),
              ),
            ),
        ],
      );
    }
    if (_q >= d.questions.length) {
      final stars = mirrorStars(_predictionOk, _correct, d.questions.length);
      return Scaffold(
        appBar: AppBar(title: Text(d.text('settle', {'title': _ttlName}))),
        body: Center(
          child: Text(
            d.text('result', {
              'correct': _correct,
              'total': d.questions.length,
              'stars': stars,
            }),
            key: const Key('mirror-series-result'),
          ),
        ),
      );
    }
    final q = d.questions[_q];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          d.text('quizTitle', {
            'title': _ttlName,
            'n': _q + 1,
            'total': d.questions.length,
          }),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(q.q),
          for (final (i, o) in q.options.indexed)
            OutlinedButton(
              key: Key('mirror-opt-$i'),
              onPressed: _picked != null
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (q.isCorrect(i)) _correct++;
                    }),
              child: Text('${String.fromCharCode(65 + i)}：$o'),
            ),
          if (_picked != null) ...[
            Text(
              q.isCorrect(_picked!)
                  ? d.text('correct')
                  : d.text('wrong', {'answer': q.options[q.answer]}),
            ),
            ElevatedButton(
              key: const Key('mirror-series-next'),
              onPressed: () => setState(() {
                _q++;
                _picked = null;
              }),
              child: Text(
                _q == d.questions.length - 1
                    ? d.text('toSettle')
                    : d.text('next'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
