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
import 'physics_settlement.dart';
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
          _NoiseAttenuation(
            key: const Key('w2-attenuation'),
            data: d,
            placements: pl,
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
        final weakest = d.weakest(_build!.placements);
        final predOk = _predicted == weakest;
        c.add(
          Ch02WorkshopDoneView(
            data: d,
            predictionOk: predOk,
            // 全部满档时没有「最薄弱」的标准答案，预测不计对错（PH-IN-159）。
            predictionGraded: weakest != 'none',
            attempt: _attempt,
            onReplay: () => setState(() {
              _phase = _Phase.intro;
              _predicted = null;
              _summaryPick = null;
              _summaryOk = false;
              _attempt = 0;
            }),
          ),
        );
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

/// 工坊结算：换成统一结算页（PH-IN-83）。
class Ch02WorkshopDoneView extends StatelessWidget {
  const Ch02WorkshopDoneView({
    super.key,
    required this.data,
    required this.predictionOk,
    required this.attempt,
    this.predictionGraded = true,
    this.onReplay,
  });

  final SoundproofData data;
  final bool predictionOk;
  final int attempt;

  /// 预测题有标准答案才计对错；无标准答案时不计入答对数。
  final bool predictionGraded;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final stars = SoundproofData.stars(
      attempt: attempt,
      predictionOk: predictionOk,
    );
    return PhysicsSettlement(
      key: const Key('w2-settlement'),
      results: [if (predictionGraded) predictionOk, attempt <= 2],
      summaryLine: d.text('stars', {
        'stars': stars,
        'attempt': attempt,
        'pred': d.text(predictionOk ? 'predOk' : 'predOff'),
      }),
      learned: [
        SettlementLearnedItem(
          title: d.text('doneTitle'),
          explanation: d.text('takeaway', {'s': d.takeaway}),
        ),
      ],
      onReplay: onReplay,
      onBackToLesson: () => Navigator.of(context).maybePop(),
    );
  }
}

/// 检验页的房间示意：室外噪声满格，逐个部位按所放部件的隔声档衰减。
/// 档位从 SoundproofData 推出；颜色之外同时给出百分比文字。
class _NoiseAttenuation extends StatelessWidget {
  const _NoiseAttenuation({
    super.key,
    required this.data,
    required this.placements,
  });

  final SoundproofData data;
  final Placements placements;

  @override
  Widget build(BuildContext context) {
    final tiers = {for (final p in data.parts) p.part.id: p.tier};
    final labels = {for (final p in data.parts) p.part.id: p.part.label};
    // 每个部位按档位保留的噪声比例：低档留 0.8，中档 0.5，高档 0。
    const keep = [0.8, 0.5, 0.0];
    var level = 1.0;
    final rows = <Widget>[_bar('室外噪声', 1.0, const Color(0xFFB91C1C))];
    for (final s in data.slots) {
      final id = placements[s.id];
      final t = tiers[id] ?? 0;
      level *= 1 - (1 - keep[t]) / data.slots.length;
      final name = data.slotLabels[s.id];
      final part = labels[id] ?? '未放';
      rows.add(_bar('$name：$part', level, const Color(0xFFC2410C)));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }

  Widget _bar(String label, double v, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label，噪声 ${(v * 100).round()}%'),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: v,
            minHeight: 14,
            color: color,
            backgroundColor: const Color(0xFFE5E7EB),
          ),
        ),
      ],
    ),
  );
}
