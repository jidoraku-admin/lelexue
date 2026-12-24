// 第二章工坊「隔音房间模型」页面（PH-W2）：情境 → 设计 → 预测 → 检验 → 总结。
// 失败可撤回、清空、再挑战，不扣经验；无计时；预测提交后不可更改。
import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'core/catalog.dart';
import 'feedback_entry.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import 'build_button_theme.dart';

import 'ch02_workshop_soundproof.dart';
import 'hub_texts.dart';

class Ch02WorkshopSoundproofPage extends StatefulWidget {
  const Ch02WorkshopSoundproofPage({super.key, this.source, this.onAnswer});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;
  final AnswerReporter? onAnswer;

  @override
  State<Ch02WorkshopSoundproofPage> createState() =>
      _Ch02WorkshopSoundproofPageState();
}

enum _Phase { intro, build, predict, test, sort, summary, done }

class _Ch02WorkshopSoundproofPageState
    extends State<Ch02WorkshopSoundproofPage> {
  String get _title => _data == null
      ? PhysicsCatalog.current.unit(2).title
      : _data!.text('pageTitle');
  SoundproofData? _data;
  Object? _error;
  _Phase _phase = _Phase.intro;
  DragBuildEngine? _build;
  SortEngine? _sort;
  int _attempt = 0;
  String? _predicted;
  int? _summaryPick;
  bool _summaryOk = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseSoundproofData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch02-workshop-soundproof.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseSoundproofData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _toBuild(SoundproofData d) {
    _build = DragBuildEngine()
      ..start(
        d.buildConfig(
          onAnswer: (a) => widget.onAnswer?.call(a),
          onResult: (r) {
            _attempt = r.attempt;
            if (r.completed) _phase = _Phase.predict;
          },
        ),
      );
    setState(() => _phase = _Phase.build);
  }

  void _toSort(SoundproofData d) {
    _sort = SortEngine()
      ..start(
        d.sort((a) => widget.onAnswer?.call(a), (r) {
          if (r.completed) _phase = _Phase.summary;
        }),
      );
    setState(() => _phase = _Phase.sort);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: LevelLoadFailedText()),
      );
    }
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final c = <Widget>[];
    switch (_phase) {
      case _Phase.intro:
        c.addAll([
          Text(d.text('scenario', {'s': d.scenario})),
          for (final a in d.analysis) Text('$hubBullet$a'),
          LxButton.primary(
            key: const Key('w2-start'),
            onPressed: () => _toBuild(d),
            label: d.text('startBuild'),
          ),
          LxButton.secondary(
            key: const Key('w2-skip'),
            onPressed: () => _toBuild(d),
            label: d.text('skipAnalysis'),
          ),
        ]);
      case _Phase.build:
        c.addAll([
          Text(d.text('buildHint', {'s': d.buildHint})),
          BuildButtonTheme(
            child: DragBuildView(
              key: const Key('w2-build'),
              engine: _build!,
              onSubmitted: (_) => setState(() {}),
            ),
          ),
        ]);
      case _Phase.predict:
        final p = d.prediction;
        c.addAll([
          Text(d.text('predict', {'q': p.q})),
          for (final (id, label) in p.options)
            LxButton.secondary(
              key: Key('w2-pred-$id'),
              onPressed: _predicted != null
                  ? null
                  : () => setState(() => _predicted = id),
              label: label,
            ),
          if (_predicted != null)
            LxButton.primary(
              key: const Key('w2-to-test'),
              onPressed: () => setState(() => _phase = _Phase.test),
              label: d.text('startTest'),
            ),
        ]);
      case _Phase.test:
        final pl = _build!.placements;
        final ok = _predicted == d.weakest(pl);
        c.addAll([
          Text(
            d.text('noise', {'level': d.text('noise${d.noiseLevel(pl)}')}),
            key: const Key('w2-noise'),
          ),
          for (final line in d.explain(pl)) Text(line),
          Text(
            ok
                ? d.text('predMatch')
                : d.text('predMismatch', {'why': d.prediction.why}),
            key: const Key('w2-pred-result'),
          ),
          LxButton.primary(
            key: const Key('w2-to-sort'),
            onPressed: () => _toSort(d),
            label: d.text('toSort'),
          ),
        ]);
      case _Phase.sort:
        c.addAll([
          Text(d.text('sortTitle')),
          SortOrderView(
            key: const Key('w2-sort'),
            engine: _sort!,
            onSubmitted: (r) {
              if (r.completed) setState(() {});
            },
          ),
        ]);
      case _Phase.summary:
        final s = d.summary;
        c.addAll([
          Text(d.text('summaryTitle', {'q': s.q})),
          for (var i = 0; i < s.options.length; i++)
            LxButton.secondary(
              key: Key('w2-sum-$i'),
              onPressed: _summaryOk
                  ? null
                  : () => setState(() {
                      _summaryPick = i;
                      _summaryOk = i == s.answer;
                    }),
              label: s.options[i],
            ),
          if (_summaryPick != null && !_summaryOk) Text(d.text('retry')),
          if (_summaryOk) ...[
            Text(s.why),
            LxButton.primary(
              key: const Key('w2-finish'),
              onPressed: () => setState(() => _phase = _Phase.done),
              label: d.text('finish'),
            ),
          ],
        ]);
      case _Phase.done:
        final predOk = _predicted == d.weakest(_build!.placements);
        final stars = SoundproofData.stars(
          attempt: _attempt,
          predictionOk: predOk,
        );
        c.addAll([
          Text(d.text('doneTitle')),
          Text(
            d.text('stars', {
              'stars': stars,
              'attempt': _attempt,
              'pred': d.text(predOk ? 'predOk' : 'predOff'),
            }),
            key: const Key('w2-stars'),
          ),
          Text(d.text('takeaway', {'s': d.takeaway})),
        ]);
    }
    return LessonScaffold(
      subject: 'physics',
      title: _title,
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch02_workshop_soundproof',
        kind: FeedbackTargetKind.game,
        unit: 'u2',
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: c),
    );
  }
}
