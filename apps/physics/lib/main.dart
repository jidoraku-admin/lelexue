import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart'
    show
        LessonScaffold,
        LxButton,
        LxCard,
        LxColors,
        LxTheme,
        SettlementLearnedItem;

import 'audio/audio_sfx_player.dart';
import 'audio/sfx_cues.dart';
import 'concept/concept_player.dart';
import 'core/catalog.dart';
import 'core/catalog_gate.dart';
import 'core/physics_assets.dart';
import 'effects/first_clear_effect.dart';
import 'data/ch01_questions.dart';
import 'feedback_entry.dart';
import 'first_slice_questions.dart';
import 'hub_texts.dart';
import 'lamp/lamp_coach.dart';
import 'lamp/lamp_state_machine.dart';
import 'mastery/mastery_settlement.dart';
import 'physics_settlement.dart';
import 'story/race_story.dart' show StorySegment;
import 'story/story_chain.dart';
import 'story/story_data.dart';

void main() => runApp(const PhysicsFirstSliceApp());

class PhysicsFirstSliceApp extends StatelessWidget {
  const PhysicsFirstSliceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (_) => HubTexts.cached?['title'] ?? '',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      builder: (_, child) => PhysicsContentWidth(child: child!),
      home: PhysicsCatalogGate(
        child: Ch01Loader(
          builder: (_, q) => FirstSlicePage(
            questions: q.p1,
            knowledgePointId: q.p1KnowledgePointId,
            texts: q.p1Texts,
          ),
        ),
      ),
    );
  }
}

class FirstSlicePage extends StatefulWidget {
  const FirstSlicePage({
    super.key,
    required this.questions,
    this.knowledgePointId = '',
    this.texts = const {},
  });

  final List<SliceQuestion> questions;

  /// 本关知识点 id，来自题库数据。
  final String knowledgePointId;

  /// 本关文案，来自题库数据 `texts`。
  final Map<String, String> texts;

  @override
  State<FirstSlicePage> createState() => _FirstSlicePageState();
}

class _FirstSlicePageState extends State<FirstSlicePage> {
  int _index = 0;
  final List<bool> _rulerResults = [];
  String _feedback = '';
  bool? _lastCorrect;
  // 设计稿 §7.1：首关开头的「灯灯」引导，学生点「知道了」后收起。
  bool _introDismissed = false;
  final LampCoachController _lamp = LampCoachController();
  final AudioSfxPlayer _sfx = AudioSfxPlayer();

  @override
  void dispose() {
    _lamp.dispose();
    _sfx.dispose();
    super.dispose();
  }

  // 刻度尺题的点选状态（单位 cm）
  double? _tapStartCm;
  double? _tapEndCm;

  SliceQuestion get _q => widget.questions[_index];
  bool get _finished => _index >= widget.questions.length;

  String _t(String key) => widget.texts[key] ?? '';

  void _submit({double? answerCm}) {
    final correct = judgeQuestion(_q, answerCm: answerCm);
    final correctCount =
        _rulerResults.where((r) => r).length + (correct ? 1 : 0);
    final cue = sfxCueForReading(correct: correct, correctCount: correctCount);
    _sfx.play(cue);
    _lamp.fire(
      correct ? LampEvent.onCorrect : LampEvent.onWrong,
      text: cue == SfxCue.firstCorrect
          ? _t('lampFirstCorrect')
          : correct
          ? _t('lampCorrect')
          : lampWrongText(_t('lampAsk'), _t('lampWrongHint')),
    );
    setState(() {
      _rulerResults.add(correct);
      _lastCorrect = correct;
      // 设计稿 §7.1 第 3 步：第一次正确读数给出即时反馈（音效见 lib/audio/sfx_cues.dart）。
      final firstCorrect = correct && _rulerResults.where((r) => r).length == 1;
      _feedback = firstCorrect
          ? _t('feedbackFirstCorrect')
          : correct
          ? _t('feedbackCorrect')
          : _t('feedbackWrong');
    });
  }

  void _next() {
    setState(() {
      _index++;
      _feedback = '';
      _lastCorrect = null;
      _tapStartCm = null;
      _tapEndCm = null;
    });
  }

  /// 标题从目录取（A4）：首单元名与首课名；目录未加载时只显示学科名。
  String _pageTitle() {
    if (!PhysicsCatalog.isLoaded) return HubTexts.cached?['title'] ?? '';
    final u = PhysicsCatalog.current.units.first;
    return u.lessons.first.title;
  }

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'physics',
      title: _pageTitle(),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      // 此前这一关没有「报告问题」入口。放在顶栏会挤得标题（PH-IN-44，390 宽不许截断）换行，
      // 所以放在内容区右上角。单元、课取当前学习位置，题号作页面标识。
      body: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: physicsReportButton(
              targetId: 'p1_ruler',
              kind: FeedbackTargetKind.game,
              sceneId: () => _finished ? 'p1:summary' : 'p1:q${_index + 1}',
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _finished ? _buildSummary() : _buildQuestion(),
            ),
          ),
        ],
      ),
    );
  }

  // K1 长度测量概念动画（PH-101-e）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openConcept() async {
    final segment = await loadConceptOrNull('K1');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k1AnimationKey,
          service: k1ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  // 赛道测速动画故事（PH-114-c）：弹层可选观看，跳过或播完都不影响进度。
  Future<void> _openStory() async {
    // 脚本读自 assets/pep/g8a/data/story-ch01-race.json（PH-IN-24）；读取失败则不弹层。
    List<StorySegment> segments;
    try {
      segments = await loadRaceStory();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          child: StoryChain(
            segments: segments,
            service: storyServiceFor(),
            onFinished: (_) => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return LxCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t('introLine1')),
          const SizedBox(height: 4),
          Text(_t('introLine2')),
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              LxButton.secondary(
                key: const Key('concept-k1-open'),
                onPressed: _openConcept,
                label: _t('openConcept'),
                expand: false,
              ),
              LxButton.secondary(
                key: const Key('story-open'),
                onPressed: _openStory,
                label: _t('openStory'),
                expand: false,
              ),
              LxButton.secondary(
                onPressed: () => setState(() => _introDismissed = true),
                label: _t('dismissIntro'),
                expand: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion() {
    final q = _q;
    final showIntro = _index == 0 && _rulerResults.isEmpty && !_introDismissed;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showIntro) ...[_buildIntro(), const SizedBox(height: 12)],
          LampCoach(controller: _lamp, hintText: _t('lampHint')),
          const SizedBox(height: 8),
          Text(
            _t('progress')
                .replaceAll('{n}', '${_index + 1}')
                .replaceAll('{total}', '${widget.questions.length}'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          if (q is RulerQuestion) _buildRuler(q),
          const SizedBox(height: 12),
          if (_feedback.isNotEmpty)
            Text(
              _feedback,
              style: TextStyle(
                color: _lastCorrect == true ? LxColors.correct : LxColors.error,
              ),
            ),
          const SizedBox(height: 16),
          if (_lastCorrect == null)
            const SizedBox.shrink()
          else
            LxButton.primary(onPressed: _next, label: _t('next')),
        ],
      ),
    );
  }

  Widget _buildRuler(RulerQuestion q) {
    final answered = _lastCorrect != null;
    return Column(
      children: [
        Text(_t('tapHint')),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth;
            return GestureDetector(
              onTapDown: answered
                  ? null
                  : (d) {
                      final cm = (d.localPosition.dx / width) * 10.0;
                      final rounded = double.parse(cm.toStringAsFixed(2));
                      setState(() {
                        if (_tapStartCm == null) {
                          _tapStartCm = rounded;
                        } else {
                          _tapEndCm = rounded;
                        }
                      });
                    },
              child: CustomPaint(
                size: Size(width, 90),
                painter: _RulerPainter(startCm: _tapStartCm, endCm: _tapEndCm),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          _tapEndCm == null
              ? _t('tapped')
                    .replaceAll('{v}', _tapStartCm?.toStringAsFixed(2) ?? '-')
              : _t('tappedLength').replaceAll(
                  '{v}',
                  (_tapEndCm! - _tapStartCm!).abs().toStringAsFixed(2),
                ),
        ),
        const SizedBox(height: 8),
        if (!answered && _tapEndCm != null)
          LxButton.primary(
            onPressed: () =>
                _submit(answerCm: (_tapEndCm! - _tapStartCm!).abs()),
            label: _t('confirm'),
          ),
      ],
    );
  }

  Widget _buildSummary() {
    final allResults = _rulerResults;
    final ok =
        starsEarned(kind: MasteryKind.recognition, results: allResults) >= 1;
    // 徽章特效放在结算面板上方单独一条，不再叠在乐乐头部上（PH-IN-120 ⑤）。
    return Column(
      children: [
        if (ok)
          SizedBox(
            height: 110,
            child: FittedBox(
              child: FirstClearEffectPlayer(service: firstClearServiceFor()),
            ),
          ),
        Expanded(
          child: PhysicsSettlement(
            key: const Key('settlement'),
            results: allResults,
            summaryLine: settlementText(
              kind: MasteryKind.recognition,
              results: allResults,
            ),
            learned: [
              SettlementLearnedItem(
                title: '这一局的要点',
                explanation: settlementText(
                  kind: MasteryKind.recognition,
                  results: allResults,
                ),
              ),
            ],
            nextLabel: _t('backToObserve'),
            onNext: Navigator.canPop(context)
                ? () => Navigator.of(context).pop(ok)
                : null,
          ),
        ),
      ],
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({this.startCm, this.endCm});
  final double? startCm;
  final double? endCm;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = LxColors.background;
    canvas.drawRect(Offset.zero & size, bg);
    final line = Paint()
      ..color = LxColors.text
      ..strokeWidth = 1;
    final pxPerCm = size.width / 10;
    for (int i = 0; i <= 100; i++) {
      final x = i * pxPerCm / 10;
      final len = i % 10 == 0 ? 28.0 : (i % 5 == 0 ? 18.0 : 10.0);
      canvas.drawLine(Offset(x, 0), Offset(x, len), line);
    }
    for (int cm = 0; cm <= 10; cm++) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$cm',
          style: TextStyle(
            fontFamily: LxTheme.fontFamily,
            color: LxColors.text,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cm * pxPerCm - tp.width / 2, 32));
    }
    final mark = Paint()
      ..color = LxColors.subjectColor('physics')
      ..strokeWidth = 3;
    if (startCm != null) {
      final x = startCm! * pxPerCm;
      // 标记线分两段画，中间留出刻度数字（y 30～50），不盖住数字。
      canvas.drawLine(Offset(x, 0), Offset(x, 30), mark);
      canvas.drawLine(Offset(x, 50), Offset(x, size.height), mark);
    }
    if (endCm != null) {
      final x = endCm! * pxPerCm;
      // 标记线分两段画，中间留出刻度数字（y 30～50），不盖住数字。
      canvas.drawLine(Offset(x, 0), Offset(x, 30), mark);
      canvas.drawLine(Offset(x, 50), Offset(x, size.height), mark);
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter old) =>
      old.startCm != startCm || old.endCm != endCm;
}
