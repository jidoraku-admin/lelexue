// 第四章「平面镜成像」观测关整关流程（PH-404）：预测并对照，再答 5 道小题，结算 2★。
import 'core/common_texts.dart';
import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'physics_settlement.dart';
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
  MirrorData? _data;
  Object? _error;
  bool _observed = false;
  bool _predictionOk = false;
  bool _inQuiz = false;
  int _q = 0;
  int _correct = 0;
  final List<bool> _results = [];
  int? _picked;
  final Set<int> _tried = {};
  int? _trying;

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
      return LessonScaffold(
        subject: 'physics',
        title: title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_mirror_image_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: const Center(child: LevelLoadFailedText()),
      );
    }
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: title,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_mirror_image_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (!_inQuiz) {
      return Column(
        children: [
          Expanded(
            child: Ch04MirrorImageObservationPage(
              data: d,
              showSettlement: false,
              onCompared: (ok) => setState(() {
                _predictionOk = ok;
                _observed = true;
              }),
            ),
          ),
          if (_observed)
            Material(
              child: LxButton.primary(
                key: const Key('mirror-series-start'),
                onPressed: () => setState(() => _inQuiz = true),
                label: d.text('startQuiz'),
              ),
            ),
        ],
      );
    }
    if (_q >= d.questions.length) {
      final stars = mirrorStars(_predictionOk, _correct, d.questions.length);
      return LessonScaffold(
        subject: 'physics',
        title: d.text('settle', {'title': _ttlName}),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_mirror_image_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: PhysicsSettlement(
          key: const Key('mirror-series-result'),
          results: _results,
          summaryLine: d.text('result', {
            'correct': _correct,
            'total': d.questions.length,
            'stars': stars,
          }),
          learned: [
            for (final q in d.questions)
              SettlementLearnedItem(
                title: q.q,
                explanation: q.options[q.answer],
              ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    final q = d.questions[_q];
    return LessonScaffold(
      subject: 'physics',
      title: d.text('quizTitle', {
        'title': _ttlName,
        'n': _q + 1,
        'total': d.questions.length,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch04_mirror_image_series',
        kind: FeedbackTargetKind.game,
        unit: 'u4',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(q.q),
          if (q.tryDistances.isNotEmpty) ...[
            // 亲手验证再答（PH-IN-176）：蜡烛放到几个位置，像的位置画在图上。
            const SizedBox(height: 8),
            Text(d.text('tryHint')),
            SizedBox(
              height: 80,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('mirror-try-diagram'),
                painter: MirrorImagePainter(
                  _trying ?? q.tryDistances.first,
                  _trying,
                  q.tryDistances.reduce((a, b) => a > b ? a : b),
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final cm in q.tryDistances)
                  ChoiceChip(
                    key: Key('mirror-try-$cm'),
                    label: Text(d.text('tryChip', {'cm': cm})),
                    selected: _trying == cm,
                    onSelected: _picked != null
                        ? null
                        : (_) => setState(() {
                            _trying = cm;
                            _tried.add(cm);
                          }),
                  ),
              ],
            ),
            if (_trying != null)
              Text(d.text('tryReading', {'object': _trying!, 'image': _trying!})),
          ],
          for (final (i, o) in q.options.indexed)
            LxButton.secondary(
              key: Key('mirror-opt-$i'),
              onPressed: _picked != null ||
                      (q.tryDistances.isNotEmpty && _tried.isEmpty)
                  ? null
                  : () => setState(() {
                      _picked = i;
                      if (q.isCorrect(i)) _correct++;
                      _results.add(q.isCorrect(i));
                    }),
              label: '${String.fromCharCode(65 + i)}：$o',
            ),
          if (_picked != null) ...[
            Text(
              q.isCorrect(_picked!)
                  ? d.text('correct')
                  : d.text('wrong', {'answer': q.options[q.answer]}) +
                        (q.explainWrong(_picked!).isEmpty
                            ? ''
                            : ' ${q.explainWrong(_picked!)}'),
            ),
            LxButton.primary(
              key: const Key('mirror-series-next'),
              onPressed: () => setState(() {
                _q++;
                _picked = null;
                _tried.clear();
                _trying = null;
              }),
              label: _q == d.questions.length - 1
                  ? d.text('toSettle')
                  : d.text('next'),
            ),
          ],
        ],
      ),
    );
  }
}
