import 'dart:math' as math;

// 学习关播放（PH-IN-15）：一屏一件事，可暂停重看；小检查答错只重放对应屏，不出失败画面。
import '../core/catalog.dart';
import 'learn_code_figure.dart';
import 'learn_scene.dart';
import '../core/physics_assets.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/explain/explain_demo.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/explain/explain_player.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/widgets/widgets.dart';

import '../ch01_observation.dart';
import '../ch01_observation_page.dart';
import '../feedback_entry.dart';
import 'learn_data.dart';
import 'learn_sim.dart';
import 'learn_speaker.dart';
import 'learn_texts.dart';

/// 宽屏两栏的断点（与共通 LessonStepsLayout 的 kTemplateWideBreakpoint 同为 900）。
const double kLearnWideBreakpoint = 900;

/// 宽屏右栏示意图的排版宽度；整体按右栏可用空间缩放。
const double kLearnFigureDesignWidth = 400;

/// 宽屏通栏示意图（无情景图的短文字屏）的排版宽度。
const double kLearnFigureWideDesignWidth = 560;

/// 宽屏课页版心最大宽（共通默认 1200，两栏放不开示意图，放宽到 1500）。
const double kLearnContentMaxWidth = 1500;

/// 点「朗读这一屏」时交给设备朗读的文字（每屏必须有可读内容，见 learn_speaker_test）。
String learnSpokenText(LearnScreen s) {
  switch (s.type) {
    case LearnScreenType.check:
      // 只念题干：选项在屏幕上洗过牌，录音按固定顺序念会和屏幕对不上，还会先念出正确答案。
      return s.check!.stem;
    case LearnScreenType.keypoints:
      return '本节要点。${s.keyPoints.join('；')}';
    default:
      return s.text;
  }
}

class LearnLessonPage extends StatefulWidget {
  const LearnLessonPage({
    super.key,
    required this.title,
    required this.lesson,
    this.initialScreen = 0,
    this.onLearned,
    this.simBuilder,
    this.texts,
    this.explain,
    this.explainBackendFactory,
    this.speaker,
  });

  /// 测试用：换掉设备朗读，查每屏点喇叭是否真的交出了可读的文字。
  final LearnSpeaker? speaker;

  final String title;
  final LearnLesson lesson;

  /// 起始屏（练习页「回到学习」跳到对应屏）。
  final int initialScreen;

  /// 看到「本节要点」时回调一次（学完，开放练习，收入知识卡册）。
  final VoidCallback? onLearned;

  /// 按 simId 给出只读模拟页（观测页前移为学习屏；不判星、不产生掌握事件）。
  final Widget Function(String simId)? simBuilder;

  /// 界面文案；为空则读取 learn/ui.json。
  final LearnTexts? texts;

  /// 本课讲解（PH-IN-40）；有则在第一屏上方显示讲解播放器，缺片显示文字讲解。
  final ExplainLesson? explain;

  /// 讲解视频后端；默认用 video_player。
  final StoryFilmBackendFactory? explainBackendFactory;

  @override
  State<LearnLessonPage> createState() => _LearnLessonPageState();
}

class _LearnLessonPageState extends State<LearnLessonPage> {
  final _scroll = ScrollController();

  late int _i = widget.initialScreen.clamp(0, widget.lesson.screens.length - 1);
  int? _picked;
  bool _notified = false;
  bool _replayHint = false;
  LearnTexts? _tx;
  Object? _txError;

  late final LearnSpeaker _speaker = widget.speaker ?? createDeviceSpeaker();
  bool _speakerHint = false;

  @override
  void dispose() {
    _speaker.stop();
    _scroll.dispose();
    super.dispose();
  }

  /// 本屏朗读内容：设备朗读兜底，文字只交给本机，不上传（PH-IN-102）。
  String _spoken(LearnScreen s) => learnSpokenText(s);

  void _readAloud() {
    if (!_speaker.supported) {
      setState(() => _speakerHint = true);
      return;
    }
    _speaker.speak(_spoken(_s));
  }

  LearnScreen get _s => widget.lesson.screens[_i];

  void _go(int i, {bool replay = false}) {
    setState(() {
      _replayHint = replay;
      _i = i.clamp(0, widget.lesson.screens.length - 1);
      _picked = null;
      _speakerHint = false;
    });
    _speaker.stop();
    _maybeFinish();
  }

  void _maybeFinish() {
    if (_s.type == LearnScreenType.keypoints && !_notified) {
      _notified = true;
      widget.onLearned?.call();
    }
  }

  @override
  void initState() {
    super.initState();
    _tx = widget.texts;
    if (_tx == null) {
      loadLearnTexts()
          .then((t) {
            if (mounted) setState(() => _tx = t);
          })
          .catchError((Object e) {
            if (mounted) setState(() => _txError = e);
          });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeFinish());
  }

  @override
  Widget build(BuildContext context) {
    final tx = _tx;
    if (tx == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _txError == null
              ? const CircularProgressIndicator()
              : const Icon(Icons.error_outline),
        ),
      );
    }
    final total = widget.lesson.screens.length;
    final s = _s;
    final isLast = _i == total - 1;
    final checkOpen =
        s.type == LearnScreenType.check && _picked != s.check!.answer;
    return LessonScaffold(
      subject: 'physics',
      contentMaxWidth: kLearnContentMaxWidth,
      title: tx.fill('lessonTitle', {'title': widget.title}),
      phase: 0,
      step: _i + 1,
      total: total,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: widget.lesson.lessonId,
        kind: FeedbackTargetKind.video,
        unit: widget.lesson.lessonId.split('-').first,
        lesson: widget.lesson.lessonId,
        // 第几屏：服务端标识只收字母数字和 _.:-，不能带 #。
        sceneId: () => '${widget.lesson.lessonId}:s${_i + 1}',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tx.fill('progress', {'n': _i + 1, 'total': total}),
              key: const Key('learn-progress'),
            ),
            const SizedBox(height: 12),
            if (_i == 0 && widget.lesson.goal != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                // 「学完你能」收成小字，别压过下面的问题正文。
                child: Text(
                  widget.lesson.goal!,
                  key: const Key('learn-goal'),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: Color(0xFF5B6478),
                  ),
                ),
              ),
            if (_replayHint)
              Text(tx['replayHint'], key: const Key('learn-replay-hint')),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  // 矮视口（360×640 手机）：缩小配图与字号，检查屏不放配图，
                  // 让题干和选项不被底栏截断（PH-IN-177）。
                  final compact = c.maxHeight < 420;
                  if (c.maxWidth >= kLearnWideBreakpoint &&
                      (s.figure != null || s.visual != null)) {
                    return _wideTwoColumn(s, tx, c);
                  }
                  return Scrollbar(
                    controller: _scroll,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight),
                        // 纯文字屏内容居中放大，下半屏不留整块空白（PH-IN-42）；
                        // 检查屏、动手屏内容靠上，偏高视口不会整块往下沉出大片空白。
                        child: Column(
                          mainAxisAlignment: _centered(s)
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s.scene != null) ...[
                              KeyedSubtree(
                                key: ValueKey('learn-scene-$_i'),
                                child: learnScene(
                                  s.scene!,
                                  maxWidth: c.maxWidth >= kLearnWideBreakpoint
                                      ? kSceneMaxWidth
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_i == 0 && widget.explain != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                // 讲解片段随整屏一起滚动，不再固定 300 高自己内部滚（PH-IN-100）。
                                child: ExplainPlayer(
                                  key: const Key('learn-explain'),
                                  lesson: widget.explain!,
                                  backendFactory:
                                      widget.explainBackendFactory ??
                                      VideoPlayerStoryFilmBackend.new,
                                ),
                              ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                visualDensity: compact
                                    ? VisualDensity.compact
                                    : VisualDensity.standard,
                                key: const Key('learn-speaker'),
                                tooltip: '朗读这一屏',
                                icon: const Icon(Icons.volume_up),
                                onPressed: _readAloud,
                              ),
                            ),
                            if (_speakerHint)
                              const Text(
                                '这台设备暂时不能朗读，请自己读一读。',
                                key: Key('learn-speaker-hint'),
                              ),
                            _centered(s)
                                ? Center(child: _body(s, tx, compact))
                                : Align(
                                    alignment: Alignment.topCenter,
                                    child: _body(s, tx, compact),
                                  ),
                            if (s.figure != null &&
                                !(compact &&
                                    s.type == LearnScreenType.check)) ...[
                              const SizedBox(height: 12),
                              _figureWidget(s, compact),
                            ],
                            if (s.visual != null) ...[
                              const SizedBox(height: 16),
                              _visualWidget(s),
                            ],
                            // 底部留白：正文滚到底时不被「上一屏／下一屏」按钮压住。
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              children: [
                LxButton.secondary(
                  key: const Key('learn-prev'),
                  onPressed: _i > 0 ? () => _go(_i - 1) : null,
                  label: tx['prev'],
                  expand: false,
                ),
                const Spacer(),
                if (isLast)
                  LxButton.primary(
                    key: const Key('learn-done'),
                    onPressed: () => _finish(tx),
                    label: tx['done'],
                    expand: false,
                  )
                else if (!checkOpen)
                  LxButton.primary(
                    key: const Key('learn-next'),
                    onPressed: () => _go(_i + 1),
                    label: tx['next'],
                    expand: false,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 学完：先给完成反馈（要点卡已收入），确认后再回列表（PH-IN-120 ⑦）。
  Future<void> _finish(LearnTexts tx) async {
    // 学完弹窗只有一个主按钮「去练习」，点了直接进练习；点弹窗外面则回到课程。
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('learn-done-dialog'),
        title: Text(tx['doneTitle']),
        content: Text(tx['doneBody']),
        actions: [
          LxButton.primary(
            key: const Key('learn-done-practice'),
            onPressed: () => Navigator.of(ctx).pop(true),
            label: tx['donePractice'],
            expand: false,
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop(go == true);
  }

  bool _centered(LearnScreen s) =>
      s.type == LearnScreenType.phenomenon ||
      s.type == LearnScreenType.card ||
      s.type == LearnScreenType.keypoints;

  Widget _figureWidget(LearnScreen s, bool compact) {
    if (isCodeFigure(s.figure)) {
      return KeyedSubtree(
        key: ValueKey('learn-figure-$_i'),
        child: learnCodeFigure(s.figure!),
      );
    }
    return SizedBox(
      height: compact ? 104 : 140,
      child: SvgPicture.asset(
        '${PhysicsCatalog.current.root}${s.figure}',
        key: ValueKey('learn-figure-$_i'),
        fit: BoxFit.contain,
        placeholderBuilder: (_) => const SizedBox.shrink(),
      ),
    );
  }

  Widget _visualWidget(LearnScreen s) =>
      s.visual!.template == ExplainTemplates.stepThrough
      ? _LearnStepList(key: ValueKey('learn-visual-$_i'), data: s.visual!.data)
      : ExplainDemoView(key: ValueKey('learn-visual-$_i'), spec: s.visual!);

  /// 宽屏（≥900）有示意图的屏。
  /// - 有情景图（第 1 屏）或正文较长：左（flex 11）情景图 + 朗读 + 问题和正文，右（flex 9）示意图，
  ///   示意图与情景图顶端对齐，按右栏宽（不够高则按高）整体放大。
  /// - 无情景图且正文短（如 ch04-l2、ch05-l3 的首屏）：正文在上，示意图横跨全宽在下。
  /// 间距与共通 LessonStepsLayout 一致（外边距 16、两栏间距 24）。一屏内看全，不被底栏挡住。
  Widget _wideTwoColumn(LearnScreen s, LearnTexts tx, BoxConstraints c) {
    final stacked = s.scene == null && s.text.length <= 120;
    Widget figures(double designWidth) => _WideFigurePane(
      designWidth: designWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.figure != null) _figureWidget(s, false),
          if (s.visual != null) ...[
            const SizedBox(height: 16),
            _visualWidget(s),
          ],
        ],
      ),
    );
    final speaker = Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        visualDensity: VisualDensity.compact,
        key: const Key('learn-speaker'),
        tooltip: '朗读这一屏',
        icon: const Icon(Icons.volume_up),
        onPressed: _readAloud,
      ),
    );
    final hint = _speakerHint
        ? const Text('这台设备暂时不能朗读，请自己读一读。', key: Key('learn-speaker-hint'))
        : const SizedBox.shrink();
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          speaker,
          hint,
          _body(s, tx, false, true),
          const SizedBox(height: 12),
          Expanded(child: figures(kLearnFigureWideDesignWidth)),
        ],
      );
    }
    // 左栏：情景图高度 = 可用高度 − 朗读条与正文所需高度（按字数估行数），整张不裁，正文放得下。
    final fs = s.text.length > 150 ? 16.0 : (s.text.length > 90 ? 18.0 : 20.0);
    final colW = (c.maxWidth - 24) * 11 / 20;
    final lines = (s.text.length / (colW / fs)).ceil().clamp(1, 12);
    final reserve = 48 + 8 + (lines + 1) * fs * 1.5 + 12;
    final sceneMaxH = (c.maxHeight - reserve).clamp(120.0, 420.0);
    final left = SingleChildScrollView(
      controller: _scroll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.scene != null) ...[
            KeyedSubtree(
              key: ValueKey('learn-scene-$_i'),
              child: learnScene(s.scene!, maxWidth: sceneMaxH * kSceneAspect),
            ),
            const SizedBox(height: 8),
          ],
          if (_i == 0 && widget.explain != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ExplainPlayer(
                key: const Key('learn-explain'),
                lesson: widget.explain!,
                backendFactory:
                    widget.explainBackendFactory ??
                    VideoPlayerStoryFilmBackend.new,
              ),
            ),
          speaker,
          hint,
          _body(s, tx, false, true),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 11, child: left),
        const SizedBox(width: 24),
        Expanded(flex: 9, child: figures(kLearnFigureDesignWidth)),
      ],
    );
  }

  Widget _body(
    LearnScreen s,
    LearnTexts tx, [
    bool compact = false,
    bool wide = false,
  ]) {
    final big = TextStyle(
      fontSize: compact
          ? 16
          : wide
          ? (s.text.length > 150 ? 16 : (s.text.length > 90 ? 18 : 20))
          : (_centered(s) ? 24 : 20),
      height: compact ? 1.35 : 1.5,
    );
    switch (s.type) {
      case LearnScreenType.check:
        final c = s.check!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.stem, style: big),
            const SizedBox(height: 12),
            for (var k = 0; k < c.options.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LxButton.secondary(
                  key: Key('learn-option-$k'),
                  onPressed: _picked == c.answer
                      ? null
                      : () {
                          if (k == c.answer) {
                            setState(() => _picked = k);
                            return;
                          }
                          // 答错只重放对应屏，不出失败画面。
                          _go(c.replayScreen, replay: true);
                        },
                  label: c.options[k],
                ),
              ),
            if (_picked == c.answer)
              Text(tx['checkOk'], key: const Key('learn-check-ok')),
          ],
        );
      case LearnScreenType.keypoints:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tx['keypointsTitle'], style: big),
            for (final p in s.keyPoints)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('• $p', style: big),
              ),
            const SizedBox(height: 12),
            Text(tx['cardEarned'], key: const Key('learn-card-earned')),
          ],
        );
      case LearnScreenType.card:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.formula != null)
              Text(
                s.formula!,
                key: const Key('learn-formula'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compact ? 24 : 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 8),
            Text(s.text, style: big),
          ],
        );
      case LearnScreenType.sim:
        final id = s.simId;
        final b = widget.simBuilder;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.text, style: big),
            if (id == 'ch01_observation') ...[
              const SizedBox(height: 12),
              const _Ch01SimEmbed(),
            ] else if (id != null && b != null) ...[
              const SizedBox(height: 16),
              LxButton.primary(
                key: const Key('learn-open-sim'),
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => b(id))),
                label: tx['trySim'],
              ),
            ] else if (id != null) ...[
              const SizedBox(height: 12),
              LearnSimView(key: ValueKey('sim-$_i'), simId: id),
            ],
          ],
        );
      case LearnScreenType.phenomenon:
        return Text(s.text, style: big);
    }
  }
}

/// 学习屏内嵌的第一章只读模拟（读取失败时只显示文字，不拦学习）。
class _Ch01SimEmbed extends StatelessWidget {
  const _Ch01SimEmbed();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<ObservationScenario>, Map<String, dynamic>)>(
      future: DefaultAssetBundle.of(context)
          .loadString(physicsData('ch01_observation.json'))
          .then((s) => (parseObservationScenarios(s), parseObservationUi(s))),
      builder: (context, snap) {
        if (snap.hasData && snap.data!.$1.isNotEmpty) {
          return Ch01ObservationPage(
            key: const Key('learn-sim-ch01'),
            scenario: snap.data!.$1.first,
            ui: snap.data!.$2,
            embedded: true,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

/// 学页上的分步演示：一次列全，不再自带「上一步/下一步」，
/// 避免与学页的「上一屏/下一屏」并存（PH-IN-120 ⑥）。
class _LearnStepList extends StatelessWidget {
  const _LearnStepList({super.key, required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final steps = (data['steps'] as List).cast<Map>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${i + 1}. ${steps[i]['title']}：${steps[i]['text']}',
              key: Key('learn-step-$i'),
            ),
          ),
      ],
    );
  }
}

/// 宽屏右栏：示意图按 [designWidth] 排好，整体放大到右栏宽（高度不够就缩，但最小 [kLearnMinFigureScale]，
/// 再小则右栏内上下滚动），保证图里的字不会被缩到看不清。顶端对齐。
const double kLearnMinFigureScale = 0.65;

class _WideFigurePane extends StatefulWidget {
  const _WideFigurePane({required this.designWidth, required this.child});
  final double designWidth;
  final Widget child;

  @override
  State<_WideFigurePane> createState() => _WideFigurePaneState();
}

class _WideFigurePaneState extends State<_WideFigurePane> {
  final _key = GlobalKey();
  double? _h;

  void _measure() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final h = box.size.height;
    if (_h == null || (_h! - h).abs() > 0.5) setState(() => _h = h);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
    return LayoutBuilder(
      builder: (context, c) {
        final inner = SizedBox(
          key: const Key('learn-wide-right'),
          width: widget.designWidth,
          child: KeyedSubtree(key: _key, child: widget.child),
        );
        final byWidth = c.maxWidth / widget.designWidth;
        final h = _h;
        final scale = h == null
            ? byWidth
            : math.max(
                math.min(byWidth, c.maxHeight / h),
                math.min(byWidth, kLearnMinFigureScale),
              );
        return SingleChildScrollView(
          child: SizedBox(
            width: c.maxWidth,
            height: (h ?? 0) * scale == 0 ? null : h! * scale,
            child: FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.topCenter,
              child: inner,
            ),
          ),
        );
      },
    );
  }
}
