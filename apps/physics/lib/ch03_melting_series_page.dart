// 第三章「熔化和凝固」观测关整关流程（PH-303）：3 次预测对照 + 2 道选择小题，共 5 题。
import 'dart:convert';

import 'core/common_texts.dart';
import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'feedback_entry.dart';

import 'ch03_melting_observation.dart';
import 'ch03_melting_observation_page.dart';
import 'hub_texts.dart';
import 'physics_settlement.dart';

class Ch03MeltingSeriesPage extends StatefulWidget {
  const Ch03MeltingSeriesPage({super.key, this.source, this.loader});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 测试可注入读取函数（用于模拟读取失败）；为空则读取资源文件。
  final Future<String> Function()? loader;

  @override
  State<Ch03MeltingSeriesPage> createState() => _Ch03MeltingSeriesPageState();
}

class _Ch03MeltingSeriesPageState extends State<Ch03MeltingSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(3).lessons[1].title;
  List<MeltCurve>? _curves;
  List<MeltQuestion> _questions = const [];
  Map<String, dynamic> _ui = const {};
  Object? _error;
  int _round = 0; // 先 3 轮预测对照，再 2 道选择题，最后结算
  int _correct = 0;
  final List<bool> _results = [];
  bool _roundDone = false;
  int? _picked;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _load(widget.source!);
    } else {
      (widget.loader?.call() ??
              loadPhysicsString(physicsData('ch03-melting-observation.json')))
          .then((s) {
            if (!mounted) return;
            try {
              setState(() => _load(s));
            } catch (e) {
              setState(() => _error = e);
            }
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _load(String s) {
    final ui = (jsonDecode(s) as Map<String, dynamic>)['ui'];
    if (ui is! Map<String, dynamic>) {
      throw const FormatException('ch03-melting-observation：缺少 ui 块');
    }
    _curves = parseMeltCurves(s);
    _questions = parseMeltQuestions(s);
    _ui = ui;
  }

  /// 数据读不到时无法取 ui 文案，使用这条兜底提示。

  /// 页面固定文案来自关卡数据（PH-IN-24）。
  String _t(String key) => _ui[key] as String;

  int get _total => _curves!.length + _questions.length;

  void _advance() => setState(() {
    _round++;
    _roundDone = false;
    _picked = null;
  });

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return LessonScaffold(
        subject: 'physics',
        title: _ttlName,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: (_ui['loadFailed'] as String?) != null
              ? Text(_ui['loadFailed'] as String)
              : const LevelLoadFailedText(),
        ),
      );
    }
    final curves = _curves;
    if (curves == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _ttlName,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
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
              ui: _ui,
              onCompared: (ok) {
                if (ok) _correct++;
                _results.add(ok);
                setState(() => _roundDone = true);
              },
            ),
          ),
          if (_roundDone)
            Material(
              child: LxButton.primary(
                key: const Key('melt-series-next'),
                onPressed: _advance,
                label: _t('next'),
              ),
            ),
        ],
      );
    }
    final qi = _round - curves.length;
    if (qi < _questions.length) return _question(_questions[qi], qi);
    final stars = meltStars(_correct, _total);
    return LessonScaffold(
      subject: 'physics',
      title: '$_ttlName$hubTitleJoiner${_t('settleTitle')}',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_melting_series',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: PhysicsSettlement(
        key: const Key('melt-series-result'),
        results: _results,
        summaryLine: _t('resultTemplate')
            .replaceAll('{correct}', '$_correct')
            .replaceAll('{total}', '$_total')
            .replaceAll('{stars}', '$stars'),
        learned: [
          for (final c in curves)
            SettlementLearnedItem(
              title: c.substance,
              explanation: c.plateau == null
                  ? _t('factAmorphous')
                  : _t('factCrystal')
                        .replaceAll('{from}', '${c.plateau![0]}')
                        .replaceAll('{to}', '${c.plateau![1]}')
                        .replaceAll('{point}', '${c.meltingPoint}'),
            ),
        ],
        onNext: () => Navigator.of(context).maybePop(),
        onBackToLesson: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  Widget _question(MeltQuestion q, int qi) {
    final picked = _picked;
    return LessonScaffold(
      subject: 'physics',
      title:
          "$_ttlName$hubTitleJoiner${_t('questionTitle').replaceAll('{n}', '${qi + 1}')}",
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch03_melting_series',
        kind: FeedbackTargetKind.game,
        unit: 'u3',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(q.prompt),
          for (var i = 0; i < q.options.length; i++)
            LxButton.secondary(
              key: Key('melt-q-option-$i'),
              onPressed: picked != null
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (q.judge(i)) _correct++;
                      _results.add(q.judge(i));
                    }),
              label: q.options[i],
            ),
          if (picked != null) ...[
            Text(
              q.judge(picked)
                  ? _t('correct')
                  : _t('wrongTemplate')
                        .replaceAll('{answer}', q.options[q.correctIndex]),
            ),
            LxButton.primary(
              key: const Key('melt-series-next'),
              onPressed: _advance,
              label: qi == _questions.length - 1 ? _t('finish') : _t('next'),
            ),
          ],
        ],
      ),
    );
  }
}
