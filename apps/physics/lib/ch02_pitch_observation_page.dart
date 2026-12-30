// 第二章第 2 节「声音的特性」观测关页面（PH-202）：先预测，再调节档位对照示意波形。
// 题目由 assets/data/ch02-pitch-observation.json 提供，逐题进行，答案由数据推出。
// 视觉健康（0043）：波形静态绘制，无闪烁；结论以文字给出，不依赖单一颜色。
import 'dart:convert';

import 'core/common_texts.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'ch02_pitch_observation.dart';
import 'ch02_pluck_bar.dart';
import 'physics_settlement.dart';
import 'feedback_entry.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'story/race_story.dart' show StorySegment;
import 'story/story_data.dart';
import 'story/rest_reminder_banner.dart';
import 'story/story_chain.dart';

class Ch02PitchObservationPage extends StatefulWidget {
  const Ch02PitchObservationPage({
    super.key,
    this.source,
    this.loader,
    this.embedded = false,
  });

  /// 学习屏嵌入的只读版：不带 Scaffold、不带故事弹层入口。
  final bool embedded;

  /// 测试可直接注入 JSON 文本；为空则读取 assets/data/ch02-pitch-observation.json。
  final String? source;

  /// 测试可注入读取函数（用于模拟读取失败）；为空则读取资源文件。
  final Future<String> Function()? loader;

  @override
  State<Ch02PitchObservationPage> createState() =>
      _Ch02PitchObservationPageState();
}

class _Ch02PitchObservationPageState extends State<Ch02PitchObservationPage> {
  List<PitchScenario>? _scenarios;
  Map<String, dynamic> _ui = const {};
  Object? _error;
  int _index = 0;
  int _correct = 0;
  final List<bool> _results = [];
  final List<SettlementLearnedItem> _learned = [];
  PitchPrediction? _prediction;
  int _level = 0;
  final Set<int> _touchedLevels = {};
  final Set<int> _pluckedLevels = {};
  bool _compared = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _load(widget.source!);
    } else {
      (widget.loader?.call() ??
              loadPhysicsString(physicsData('ch02-pitch-observation.json')))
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
      throw const FormatException('ch02-pitch-observation：缺少 ui 块');
    }
    _scenarios = parsePitchScenarios(s);
    _level = _scenarios!.first.minLevel;
    _ui = ui;
  }

  /// 数据读不到时无法取 ui 文案，使用这条兜底提示。

  /// 页面固定文案来自关卡数据（PH-IN-24）；{name} 占位符按 [args] 替换。
  String _t(String key, [Map<String, Object> args = const {}]) {
    var text = _ui[key] as String;
    args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    return text;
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

  // 规则 2：至少在 2 个不同档位各拨动一次后才可对照（PH-IN-163：自己动手拨，再对照）。
  bool get _canCompare => _pluckedLevels.length >= 2 && !_compared;

  void _compare(PitchScenario s) {
    if (!_canCompare) return;
    setState(() {
      _compared = true;
      final ok = s.isPredictionCorrect(_prediction!);
      if (ok) _correct++;
      _results.add(ok);
      _learned.add(
        SettlementLearnedItem(
          title: s.prompt,
          explanation: s.conclusion(_prediction!, _ui),
        ),
      );
    });
  }

  void _next(List<PitchScenario> all) {
    setState(() {
      _index++;
      _prediction = null;
      _compared = false;
      _touchedLevels.clear();
      _pluckedLevels.clear();
      if (_index < all.length) _level = all[_index].minLevel;
    });
  }

  String _feedback(PitchScenario s, PitchPrediction p) =>
      s.isPredictionCorrect(p)
      ? _t('correctFeedback')
      : _t('wrongFeedback', {'followUp': s.followUp});

  // 回声山谷第 2 段（PH-206，前置于音调观测）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openStory() async {
    final List<StorySegment> story;
    try {
      story = await loadEchoStory();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: [story[1]],
            service: echoServiceFor(),
            animationKey: echoAnimationKey,
            voiceDir: 'ch2',
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _scenarios;
    if (widget.embedded) {
      return _error != null
          ? Center(child: Text(_ui['loadFailed'] as String? ?? ''))
          : all == null
          ? const Center(child: CircularProgressIndicator())
          : _index >= all.length
          ? _summary(all)
          : _body(context, all);
    }
    return LessonScaffold(
      subject: 'physics',
      title: _ui['titleSuffix'] ?? '',
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch02_pitch_observation',
        kind: FeedbackTargetKind.game,
        unit: 'u2',
      ),
      trailing: LxIconButton(
        key: const Key('echo-story-open'),
        onPressed: _openStory,
        icon: Icons.auto_stories_rounded,
        tooltip: _ui['storyButton'] as String? ?? '',
      ),
      body: _error != null
          ? Center(
              child: (_ui['loadFailed'] as String?) != null
                  ? Text(_ui['loadFailed'] as String)
                  : const LevelLoadFailedText(),
            )
          : all == null
          ? const Center(child: CircularProgressIndicator())
          : _index >= all.length
          ? _summary(all)
          : _body(context, all),
    );
  }

  Widget _summary(List<PitchScenario> all) {
    final good = _correct * 5 >= all.length * 4;
    final tail = _t(good ? 'summaryGood' : 'summaryRetry');
    final line = _t('summaryTemplate', {
      'correct': _correct,
      'total': all.length,
      'tail': tail,
    });
    if (widget.embedded) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(16), child: Text(line)),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: PhysicsSettlement(
        key: const Key('ch2p-settlement'),
        results: _results,
        learned: _learned,
        summaryLine: line,
        onNext: () => Navigator.of(context).maybePop(),
        onReplay: () => setState(() {
          _index = 0;
          _correct = 0;
          _results.clear();
          _learned.clear();
          _prediction = null;
          _compared = false;
          _touchedLevels.clear();
          _pluckedLevels.clear();
          _level = all.first.minLevel;
        }),
        onBackToLesson: () => Navigator.of(context).maybePop(),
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
        Text(_t('progressTemplate', {'n': _index + 1, 'total': all.length})),
        const SizedBox(height: 8),
        Text(s.prompt),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final p in PitchPrediction.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: KeyedSubtree(
                    key: Key('pitch-predict-${p.name}'),
                    child: ChoiceTile(
                      subject: 'physics',
                      label: _t(p.textKey),
                      state: _prediction == p
                          ? ChoiceState.selected
                          : ChoiceState.normal,
                      onTap: _predicted ? null : () => _predict(p),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_prediction != null) ...[
          const SizedBox(height: 12),
          Text(_t('yourPrediction', {'label': _t(_prediction!.textKey)})),
          const SizedBox(height: 4),
          Text(_compared ? _feedback(s, _prediction!) : _t('predictionNoted')),
        ],
        if (_predicted) ...[
          const SizedBox(height: 24),
          Text(_t('adjustHint')),
          Slider(
            key: const Key('pitch-slider'),
            min: s.minLevel.toDouble(),
            max: s.maxLevel.toDouble(),
            divisions: s.maxLevel - s.minLevel,
            value: _level.toDouble(),
            label: _t('levelLabel', {'level': _level}),
            onChanged: _compared ? null : _setLevel,
          ),
          Text(
            _t('levelDetail', {
              'condition': s.conditionLabel,
              'level': _level,
              'cycles': cycles,
            }),
          ),
          const SizedBox(height: 8),
          PluckBar(
            key: const Key('pitch-pluck-area'),
            cycles: cycles,
            label: _t('pluckHint'),
            pluckLabel: _t('pluck'),
            onPlucked: () => setState(() => _pluckedLevels.add(_level)),
          ),
          const SizedBox(height: 8),
          LxCard(
            child: Row(
              children: [
                _PitchMeter(
                  key: const Key('pitch-meter'),
                  ratio: s.maxLevel == s.minLevel
                      ? 0.5
                      : (_level - s.minLevel) / (s.maxLevel - s.minLevel),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 120,
                    child: CustomPaint(
                      key: const Key('pitch-wave'),
                      size: const Size(double.infinity, 120),
                      painter: _WavePainter(
                        wavePoints(cycles: cycles),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const Key('pitch-compare'),
            onPressed: _canCompare ? () => _compare(s) : null,
            label: _t('compare'),
          ),
          if (_compared) ...[
            const SizedBox(height: 12),
            Text(s.conclusion(_prediction!, _ui)),
            const SizedBox(height: 12),
            LxButton.primary(
              key: const Key('pitch-next'),
              onPressed: () => _next(all),
              label: _t(_index + 1 < all.length ? 'next' : 'finish'),
            ),
          ],
        ],
      ],
    );
  }
}

/// 音高条：档位越高，亮格越多，与波形疏密同步；只靠格数与位置表达，不依赖颜色。
class _PitchMeter extends StatelessWidget {
  const _PitchMeter({super.key, required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    const cells = 6;
    final lit = 1 + (ratio * (cells - 1)).round();
    return SizedBox(
      width: 22,
      height: 120,
      child: Column(
        children: [
          for (var i = cells - 1; i >= 0; i--)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: i < lit ? LxColors.brandAccent : LxColors.starOff,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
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
