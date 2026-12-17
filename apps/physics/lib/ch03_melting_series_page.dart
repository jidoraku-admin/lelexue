// 第三章「熔化和凝固」观测关整关流程（PH-303）：3 次预测对照 + 2 道选择小题，共 5 题。
import 'core/catalog.dart';
import 'core/physics_assets.dart';
import 'package:material_ui/material_ui.dart';

import 'ch03_melting_observation.dart';
import 'ch03_melting_observation_page.dart';

class Ch03MeltingSeriesPage extends StatefulWidget {
  const Ch03MeltingSeriesPage({super.key, this.source});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<Ch03MeltingSeriesPage> createState() => _Ch03MeltingSeriesPageState();
}

class _Ch03MeltingSeriesPageState extends State<Ch03MeltingSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(3).lessons[1].title;
  List<MeltCurve>? _curves;
  List<MeltQuestion> _questions = const [];
  Object? _error;
  int _round = 0; // 先 3 轮预测对照，再 2 道选择题，最后结算
  int _correct = 0;
  bool _roundDone = false;
  int? _picked;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _load(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch03-melting-observation.json'))
          .then((s) {
            if (mounted) setState(() => _load(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _load(String s) {
    _curves = parseMeltCurves(s);
    _questions = parseMeltQuestions(s);
  }

  int get _total => _curves!.length + _questions.length;

  void _advance() => setState(() {
    _round++;
    _roundDone = false;
    _picked = null;
  });

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_ttlName)),
        body: const Center(child: Text('关卡数据读取失败，请稍后再试。')),
      );
    }
    final curves = _curves;
    if (curves == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_ttlName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_round < curves.length) {
      return Column(
        children: [
          Expanded(
            child: Ch03MeltingObservationPage(
              key: ValueKey('melt-round-$_round'),
              curve: curves[_round],
              onCompared: (ok) {
                if (ok) _correct++;
                setState(() => _roundDone = true);
              },
            ),
          ),
          if (_roundDone)
            Material(
              child: ElevatedButton(
                key: const Key('melt-series-next'),
                onPressed: _advance,
                child: const Text('下一题'),
              ),
            ),
        ],
      );
    }
    final qi = _round - curves.length;
    if (qi < _questions.length) return _question(_questions[qi], qi);
    final stars = meltStars(_correct, _total);
    return Scaffold(
      appBar: AppBar(title: Text('$_ttlName · 结算')),
      body: Center(
        child: Text(
          '答对 $_correct / $_total 题，获得 $stars★',
          key: const Key('melt-series-result'),
        ),
      ),
    );
  }

  Widget _question(MeltQuestion q, int qi) {
    final picked = _picked;
    return Scaffold(
      appBar: AppBar(title: Text('$_ttlName · 小题 ${qi + 1}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(q.prompt),
          for (var i = 0; i < q.options.length; i++)
            OutlinedButton(
              key: Key('melt-q-option-$i'),
              onPressed: picked != null
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (q.judge(i)) _correct++;
                    }),
              child: Text(q.options[i]),
            ),
          if (picked != null) ...[
            Text(
              q.judge(picked)
                  ? '回答正确。'
                  : '回答不对，正确答案：${q.options[q.correctIndex]}。',
            ),
            ElevatedButton(
              key: const Key('melt-series-next'),
              onPressed: _advance,
              child: Text(qi == _questions.length - 1 ? '结算' : '下一题'),
            ),
          ],
        ],
      ),
    );
  }
}
