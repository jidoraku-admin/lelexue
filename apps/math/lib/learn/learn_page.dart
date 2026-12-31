// 学习关播放页与知识卡册（MA-46-b，MA-RV-79 定稿第 1、3 节）。
// 一屏一件事；无倒计时、无失败画面；答错只回到对应屏重看（0043）。
import 'dart:convert';
import 'dart:math' as math;

import '../unit01/unit01_loader.dart' show loadMathAsset;

import 'package:material_ui/material_ui.dart';
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/explain/explain_all.dart';

import '../catalog/math_catalog.dart';
import '../units/film_manifest.dart';
import '../units/lesson_manifest.dart';
import '../units/unit_manifest.dart' show mathUnitLabel;

import 'package:shared/story_film/story_film_all.dart'
    show StoryFilmBackendFactory, VideoPlayerStoryFilmBackend;
import 'package:shared/widgets/widgets.dart' hide XpBar;

import '../build/block_scene.dart';
import '../feedback/math_feedback.dart';
import '../layout/math_layout.dart';
import 'learn_data.dart';
import 'learn_speaker.dart';
import 'demo_frames.dart';
import 'demo_frames_data.dart';
import 'learn_visual.dart';
import 'lesson_stage.dart';
import 'angle_demo.dart';
import 'fraction_demo.dart';
import 'steps_demo.dart';
import 'ruler_demo.dart';
import 'scale_demo.dart';

const _typeLabels = {
  'scene': '视视的问题',
  'demo': '动手试一试',
  'method': '方法小结',
  'check': '小检查',
  'keypoints': '本课要点',
};

const mathExplainManifestPath = 'assets/pep/g3a/learn/explain_manifest.json';

/// 当前册的讲解清单路径；目录未装时用默认册（三上）的路径。
String mathExplainManifestPathFor() => MathCatalogRegistry.isInstalled
    ? '${MathCatalogRegistry.current.assetBase}/learn/explain_manifest.json'
    : mathExplainManifestPath;

/// 播放一课的学习屏；学完（到达并确认「本课要点」）时调用 [onLearned]。
/// [jumpTo] 为从练习答错回链时的起始屏。
class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    required this.title,
    required this.lesson,
    required this.onLearned,
    this.jumpTo = 0,
    this.phase = 0,
    this.onBackToQuestion,
    this.goal,
    this.unitNo,
    this.lessonNo,
    this.explain,
    this.explainBackendFactory = VideoPlayerStoryFilmBackend.new,
    this.bundle,
    this.speaker,
  });

  /// 朗读后端；为空时用本机朗读（测试可注入）。
  final LearnSpeaker? speaker;

  /// 资源来源（先试 hub 包路径、再试本包路径）；测试可注入，默认 rootBundle。
  final AssetBundle? bundle;

  /// 本课讲解（MA-63，共通 S-63-c）；为空时从 assets 清单按 lessonId 读取，读不到则不显示讲解区。
  final ExplainLesson? explain;
  final StoryFilmBackendFactory explainBackendFactory;

  final String title;
  final LearnLesson lesson;
  final VoidCallback onLearned;
  final int jumpTo;

  /// 从练习（1）或闯（2）答错回来时的环节：步骤条保持原来的状态，「练」不显示未解锁。
  final int phase;

  /// 从练习/闯答错「回到学习」进来时给：屏内多一个「回到刚才那题」按钮，点后返回原题，
  /// 练习页的题号、已答、得分原样保留（学页是压在练习页上的一层）。
  final VoidCallback? onBackToQuestion;

  /// 本课学习目标（MA-51），只在第一屏显示；为空则不显示。
  final String? goal;

  /// 报告问题入口带的单元、课（MA-100）；为空时只带课 id。
  final int? unitNo;
  final int? lessonNo;

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _i = widget.jumpTo.clamp(0, widget.lesson.screens.length - 1);
  int? _picked; // 小检查当前选择
  bool _demoDone = false;
  bool _rulerZoomed = false;
  int _angleStep = 0;
  int _scaleStep = 0;
  int _fractionStep = 0;
  int _stepsShown = 0;
  final List<List<int>> _heights = [
    [1, 0, 0],
    [1, 2, 0],
    [0, 0, 1],
  ];

  int _framesStep = 0;
  ExplainLesson? _explain;

  /// 本课另外的讲解片（如第 7 单元第 5 课的「比赛场次」）：标题与可播放的讲解课；没有就为空。
  List<(String, ExplainLesson)> _extraExplain = const [];

  /// 当前看的是第几部：0 是本课主片，其后是 [_extraExplain]。
  int _film = 0;

  /// 第一屏同屏版里点了「看讲解」：页内播放讲解片（看不看都能往下学，点「回到这一屏」返回）。
  bool _filmOpen = false;
  late final LearnSpeaker _speaker = widget.speaker ?? createDeviceSpeaker();
  final ScrollController _scroll = ScrollController();
  bool _speakerHint = false;
  bool _speakerFailed = false;

  /// MA-301：朗读失败的提示改放在内容里；全局提示条会盖住「上一屏/下一屏」，
  /// 失败登记后（下一帧，提示条已弹出）马上收起，只留页内这一句。
  void _onAudioFailure() {
    if (!mounted) return;
    setState(() => _speakerFailed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioFailureReporter.messengerKey.currentState?.hideCurrentSnackBar();
    });
  }

  @override
  void dispose() {
    AudioFailureReporter.count.removeListener(_onAudioFailure);
    _speaker.stop();
    _scroll.dispose();
    _lessonScroll.dispose();
    super.dispose();
  }

  /// 本课「学」第一屏的情境舞台图（按单元、课取图）；没有图返回 null，退回主题色 + 视视。
  Widget? _stageArt() {
    final ul =
        (widget.unitNo != null && widget.lessonNo != null)
            ? (widget.unitNo!, widget.lessonNo!)
            : parseLessonId(widget.lesson.lessonId);
    if (ul == null) return null;
    return mathLessonStage(ul.$1, ul.$2);
  }

  void _readAloud() {
    if (!_speaker.supported) {
      AudioFailureReporter.report('朗读本屏', '本机没有朗读能力');
      setState(() => _speakerHint = true);
      return;
    }
    _speaker.speak(_speechText);
  }

  /// 朗读内容见 [mathLearnSpeechText]。
  String get _speechText => mathLearnSpeechText(_s);

  @override
  void initState() {
    super.initState();
    AudioFailureReporter.count.addListener(_onAudioFailure);
    _explain = widget.explain;
    if (_explain == null) _loadExplain();
  }

  Future<void> _loadExplain() async {
    try {
      Future<String> read(String p) => loadMathAsset(p, bundle: widget.bundle);
      final raw = await read(mathExplainManifestPathFor());
      final m = ExplainManifest.tryFromJson(jsonDecode(raw));
      var l = m?.lesson(widget.lesson.lessonId);
      if (l != null) {
        try {
          final film = parseFilmExplainEntries(
            jsonDecode(await read(mathFilmManifestPathFor())),
          );
          l = applyFilmEntry(l, film[l.lessonId]);
          final extra = parseFilmExtraEntries(
            jsonDecode(await read(mathFilmManifestPathFor())),
          )[l.lessonId];
          if (extra != null) {
            final base = l;
            _extraExplain = [
              for (final e in extra)
                (
                  e['title'] as String,
                  applyFilmEntry(
                    ExplainLesson(
                      lessonId: base.lessonId,
                      title: '讲解：${e['title']}',
                      script: base.script,
                    ),
                    e,
                  ),
                ),
            ];
          }
        } catch (_) {
          // 成片清单读不到：保持文字兜底。
        }
      }
      if (l != null && mounted) setState(() => _explain = l);
    } catch (_) {
      // 读不到清单：保持原有文字屏。
    }
  }

  /// 当前看的讲解片对应的讲解课（本课主片或另一部）。
  ExplainLesson get _shownExplain =>
      _film > 0 && _film <= _extraExplain.length
      ? _extraExplain[_film - 1].$2
      : _explain!;

  /// 一课有两部讲解片时，播放器上方的切换条（只有一部时不显示）。
  List<Widget> _filmTabs() {
    if (_extraExplain.isEmpty) return const [];
    final names = ['第一部', for (final e in _extraExplain) '第二部：${e.$1}'];
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (i, n) in names.indexed)
              ChoiceChip(
                key: Key('learn-film-tab-$i'),
                label: Text(n),
                selected: _film == i,
                onSelected: (_) => setState(() => _film = i),
              ),
          ],
        ),
      ),
    ];
  }

  LearnScreen get _s => widget.lesson.screens[_i];
  bool get _last => _i == widget.lesson.screens.length - 1;

  void _go(int i) => setState(() {
    _i = i;
    _picked = null;
    _demoDone = false;
    _stepsShown = 0;
    _framesStep = 0;
    _speakerHint = false;
    _filmOpen = false;
    _speaker.stop();
    // MA-300：换屏回到顶部，不带着上一屏的滚动位置（否则新屏开头几行被顶栏盖住）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  });

  void _next() {
    if (_last) {
      widget.onLearned();
      Navigator.of(context).pop();
    } else {
      _go(_i + 1);
    }
  }

  bool get _canNext {
    if (_s.type == 'check' && _s.check != null) {
      return _picked == _s.check!.answer;
    }
    return true;
  }

  /// 第一屏（情景 + 舞台图）同屏版：不滚动，舞台图占满情景卡里剩下的高度（等比缩放、居中），
  /// 题目气泡在上，「下一屏」在页底，三者同屏。
  Widget _fitMain(
    Widget stage,
    LearnScreen s, {
    required bool wide,
    bool compact = false,
  }) {
    // 矮窄屏（360×640）：头像缩小排在气泡上方、朗读钮放同一行，文字占满宽度，图按剩余高度缩放。
    final speaker = IconButton(
      visualDensity: VisualDensity.compact,
      key: const Key('learn-speaker'),
      tooltip: '朗读这一屏',
      icon: const Icon(Icons.volume_up),
      onPressed: _readAloud,
    );
    return Padding(
      key: const Key('learn-screen'),
      padding: EdgeInsets.all(compact ? 8 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 宽屏：小标题与朗读钮同一行（不再各占一行，把高度让给舞台图，图才能铺满卡宽）。
          if (wide)
            Row(
              children: [
                Text(
                  _typeLabels[s.type] ?? '',
                  key: const Key('learn-progress'),
                  style: const TextStyle(fontSize: 14),
                ),
                const Spacer(),
                SizedBox(height: 32, child: FittedBox(child: speaker)),
              ],
            )
          else
            Text(
              _typeLabels[s.type] ?? '',
              key: const Key('learn-progress'),
              style: const TextStyle(fontSize: 14),
            ),
          SizedBox(height: wide ? 4 : 8),
          if (!wide && (widget.goal ?? '').isNotEmpty) ...[
            Row(
              key: const Key('learn-goal'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 6),
                  child: Icon(
                    Icons.flag_rounded,
                    key: Key('learn-goal-icon'),
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${widget.goal}',
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: StageCard(
              key: const Key('learn-stage'),
              bubble: s.text,
              bubbleBeside: true,
              characterAbove: compact,
              bubbleFontSize: compact ? 16 : 18,
              sceneAction: compact ? speaker : null,
              characterSize: compact ? 40 : 72,
              colors: const [Color(0xFFFFF1DC), Color(0xFFFFE3BC)],
              scene:
                  SceneAssets.character('shishi_explain') ??
                  const Mascot(MascotPose.think),
              contentPadding: EdgeInsets.fromLTRB(compact ? 8 : 16, compact ? 8 : 0, compact ? 8 : 16, compact ? 8 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compact && !wide) Align(alignment: Alignment.centerLeft, child: speaker),
                  if (_speakerFailed && !_speakerHint)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        AudioFailureReporter.hint,
                        key: Key('learn-speaker-failed'),
                      ),
                    ),
                  if (_speakerHint)
                    const Text(
                      '这台设备暂时不能朗读，请自己读一读。',
                      key: Key('learn-speaker-hint'),
                    ),
                  Expanded(child: stage),
                  if (_i == 0 && _explain?.playableClip != null)
                    Padding(
                      padding: EdgeInsets.only(top: compact ? 4 : 8),
                      child: SizedBox(
                        height: 44,
                        child: FilledButton.tonalIcon(
                          key: const Key('learn-film-entry'),
                          onPressed: () => setState(() => _filmOpen = true),
                          icon: const Icon(Icons.play_circle_fill_rounded),
                          label: Text(
                            '看讲解：${_explain!.title.replaceFirst('讲解：', '')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 第一屏点「看讲解」后的页内播放视图：切换条（两部片的课）、播放器、「回到这一屏」。
  Widget _filmView(BoxConstraints box, {bool compact = false}) {
    final w = math.min(box.maxWidth - 32, 480.0);
    return Padding(
      key: const Key('learn-screen'),
      padding: EdgeInsets.all(compact ? 8 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('learn-film-back'),
              onPressed: () => setState(() => _filmOpen = false),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('回到这一屏'),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ..._filmTabs(),
                  SizedBox(
                    key: const Key('learn-explain'),
                    width: w,
                    height: math.max(420.0, w * 9 / 16 + 190),
                    child: ExplainPlayer(
                      lesson: _shownExplain,
                      key: ValueKey('learn-explain-film-$_film'),
                      backendFactory: widget.explainBackendFactory,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  final ScrollController _lessonScroll = ScrollController();

  /// 右栏「本单元课表」卡：高度不够时卡内滚动，并把当前课滚到可见位置。
  Widget _unitLessonCard(
    int unit,
    List<LessonSpec> lessons,
    Color color, {
    bool scroll = false,
  }) {
    final rows = <Widget>[
      for (final l in lessons)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                l.lessonNo == widget.lessonNo
                    ? Icons.play_circle_fill_rounded
                    : Icons.circle_outlined,
                size: 20,
                color: l.lessonNo == widget.lessonNo
                    ? color
                    : LxColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: l.lessonNo == widget.lessonNo
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: LxColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
    final head = Text(
      '${mathUnitLabel(unit)} · ${lessons.length} 课',
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: LxColors.text,
      ),
    );
    return LxCard(
      key: const Key('learn-unit-lessons'),
      padding: const EdgeInsets.all(18),
      child: scroll
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                head,
                const SizedBox(height: 8),
                Expanded(
                  child: Scrollbar(
                    controller: _lessonScroll,
                    thumbVisibility: true,
                    child: ListView(
                      key: const Key('learn-unit-lessons-list'),
                      controller: _lessonScroll,
                      padding: EdgeInsets.zero,
                      children: rows,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [head, const SizedBox(height: 8), ...rows],
            ),
    );
  }

  void _scrollLessonIntoView() {
    if (!_lessonScroll.hasClients) return;
    final unit = widget.unitNo;
    if (unit == null) return;
    final idx = lessonsOfUnit(unit).toList().indexWhere(
      (l) => l.lessonNo == widget.lessonNo,
    );
    if (idx < 0) return;
    const rowH = 36.0; // 一行约 20 图标 + 上下各 4 间距，取近似值
    final target = (idx * rowH - rowH).clamp(
      0.0,
      _lessonScroll.position.maxScrollExtent,
    );
    _lessonScroll.jumpTo(target);
  }

  /// 宽屏右栏：本课目标、本课 N 屏路线、本单元课表（高亮当前课）。
  Widget _sidePanel(int total, {bool fillHeight = false}) {
    final color = LxColors.subjectColor('math');
    final goal = widget.goal ?? '';
    final unit = widget.unitNo;
    final lessons = unit == null
        ? const <LessonSpec>[]
        : lessonsOfUnit(unit).toList();
    return Column(
      key: const Key('learn-side'),
      mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (goal.isNotEmpty)
          Container(
            key: const Key('learn-goal-side'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LxColors.subjectGradient('math'),
              borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '本课学习目标',
                  style: TextStyle(fontSize: 14, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  goal,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        if (goal.isNotEmpty) const SizedBox(height: 14),
        LxCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '这一课怎么学',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  Text(
                    '共 $total 屏',
                    style: const TextStyle(
                      fontSize: 14,
                      color: LxColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var k = 0; k < total; k++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: k == _i
                              ? color
                              : (k < _i
                                    ? LxColors.subjectTint('math')
                                    : const Color(0xFFEEF1F8)),
                        ),
                        child: Text(
                          '${k + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: k == _i ? Colors.white : color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _typeLabels[widget.lesson.screens[k].type] ?? '',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: k == _i
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: LxColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (lessons.isNotEmpty) ...[
          const SizedBox(height: 14),
          if (fillHeight)
            Expanded(child: _unitLessonCard(unit!, lessons, color, scroll: true))
          else
            _unitLessonCard(unit!, lessons, color),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final total = widget.lesson.screens.length;
    return LessonScaffold(
      subject: 'math',
      title: widget.title,
      phase: widget.phase,
      step: _i + 1,
      total: total,
      stepUnit: '屏',
      onClose: () => Navigator.of(context).maybePop(),
      report: MathFeedback.forGame(
        gameId: 'learn:${widget.lesson.lessonId}',
        unit: widget.unitNo,
        lesson: widget.lessonNo,
        stateId: () => 'learn:${widget.lesson.lessonId}:screen${_i + 1}',
      ),
      // 版心由共通 LessonScaffold（LxContentFrame，S-65-a）提供：宽屏居中并放大。
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // MA-200：矮屏（360×640）上内容区只剩约 400 高：字号、配图收一点，
                // 并常显滚动条，孩子知道往下还有内容（选项、按钮提示不再藏在底栏下面）。
                final compact = box.maxHeight < 470;
                final wide = box.maxWidth >= 960;
                // 第一屏有情景舞台图：高度够就「题目、图、按钮」同屏不滚动，图按剩余高度等比缩放；
                // 矮屏（360×640）头像缩小放到气泡上方，文字占满宽度，图按剩余高度缩放。
                final stage = (_i == 0 && s.type == 'scene') ? _stageArt() : null;
                final fit = stage != null;
                final main = fit
                    ? (_filmOpen && _explain?.playableClip != null
                        ? _filmView(box, compact: compact)
                        : _fitMain(stage, s, wide: wide, compact: compact))
                    : Scrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    key: const Key('learn-screen'),
                    padding: const EdgeInsets.all(16),
                    // MA-66：内容至少撑满可视高度并垂直居中，下半屏不整块空白。
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: box.maxHeight - 32,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // MA-300：喇叭放在小标签同一行右侧（长文字屏喇叭不会被挤到底栏下面）。
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _typeLabels[s.type] ?? '',
                                    key: const Key('learn-progress'),
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                _speakerButton(compact),
                              ],
                            ),
                            SizedBox(height: compact ? 4 : 12),
                            if (!wide && _i == 0 && (widget.goal ?? '').isNotEmpty) ...[
                              Row(
                                key: const Key('learn-goal'),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2, right: 6),
                                    child: Icon(
                                      Icons.flag_rounded,
                                      key: Key('learn-goal-icon'),
                                      size: 20,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${widget.goal}',
                                      style: TextStyle(
                                        fontSize: compact ? 14 : 16,
                                        height: compact ? 1.35 : 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: compact ? 6 : 12),
                            ],
                            if (s.type == 'scene')
                              StageCard(
                                key: const Key('learn-stage'),
                                bubble: s.text,
                                bubbleBeside: true,
                                // 矮屏：头像缩小排在气泡上方、朗读钮同一行，文字占满宽度。
                                characterAbove: compact,
                                bubbleFontSize: compact ? 16 : 18,
                                // 朗读钮已在上方小标签同一行（_speakerButton），这里不再放第二个。
                                characterSize: compact ? 40 : 96,
                                colors: const [
                                  Color(0xFFFFF1DC),
                                  Color(0xFFFFE3BC),
                                ],
                                scene:
                                    SceneAssets.character('shishi_explain') ??
                                    const Mascot(MascotPose.think),
                                contentPadding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  12,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (stage != null) ...[
                                      stage,
                                      const SizedBox(height: 12),
                                    ],
                                    if (_speakerFailed && !_speakerHint)
                                      const Padding(
                                        padding: EdgeInsets.only(bottom: 8),
                                        child: Text(
                                          AudioFailureReporter.hint,
                                          key: Key('learn-speaker-failed'),
                                        ),
                                      ),
                                    if (_speakerHint)
                                      const Text(
                                        '这台设备暂时不能朗读，请自己读一读。',
                                        key: Key('learn-speaker-hint'),
                                      ),
                                    const SizedBox(height: 8),
                                    if (learnVisualKnown(s.visual)) ...[
                                      if (compact &&
                                          !learnVisualSelfSized(s.visual))
                                        // 矮屏上静态配图等比收到 120 高，选项和按钮不再被推到底栏下面。
                                        SizedBox(
                                          height: 120,
                                          child: FittedBox(
                                            child: SizedBox(
                                              width: box.maxWidth - 32,
                                              height: 140,
                                              child: LearnVisual(id: s.visual!, reveal: _revealFor(s)),
                                            ),
                                          ),
                                        )
                                      else
                                        LearnVisual(id: s.visual!, reveal: _revealFor(s)),
                                      SizedBox(height: compact ? 8 : 16),
                                    ],
                                    if (_i == 0 &&
                                        _explain != null &&
                                        (stage == null ||
                                            _explain!.playableClip != null))
                                      ..._filmTabs(),
                                    if (_i == 0 &&
                                        _explain != null &&
                                        (stage == null ||
                                            _explain!.playableClip != null))
                                      // MA-300：宽屏限宽居中，按宽度定高（16:9 画面加控件刚好放下）。
                                      Center(
                                        child: SizedBox(
                                          key: const Key('learn-explain'),
                                          width: math.min(box.maxWidth - 64, 480.0),
                                          height: math.max(
                                            420.0,
                                            math.min(box.maxWidth - 64, 480.0) * 9 / 16 + 190,
                                          ),
                                          child: ExplainPlayer(
                                            lesson: _shownExplain,
                                            key: ValueKey('learn-explain-film-$_film'),
                                            backendFactory: widget.explainBackendFactory,
                                          ),
                                        ),
                                      ),
                                    if (s.type == 'demo' &&
                                        !learnVisualSelfSized(s.visual))
                                      _demo(),
                                    if (s.type == 'check' && s.check != null)
                                      _check(s.check!),
                                    if (s.type == 'keypoints')
                                      for (final k in s.keyPoints)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Text(
                                            '• $k',
                                            style: const TextStyle(fontSize: 18),
                                          ),
                                        ),
                                  ],
                                ),
                              )
                            else ...[
                            // MA-300：矮屏上检查屏、要点屏的大标题和上面的小标签重复，去掉它，
                            // 把地方让给选项和要点（360×640 下选项原来只露出第 1 个）。
                            if (!(compact &&
                                (s.type == 'check' || s.type == 'keypoints') &&
                                s.text == _typeLabels[s.type]))
                              _screenText(s.text, compact),
                            if (_speakerFailed && !_speakerHint)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text(
                                  AudioFailureReporter.hint,
                                  key: Key('learn-speaker-failed'),
                                ),
                              ),
                            if (_speakerHint)
                              const Text(
                                '这台设备暂时不能朗读，请自己读一读。',
                                key: Key('learn-speaker-hint'),
                              ),
                            const SizedBox(height: 8),
                            // MA-301：矮屏上要点超过 4 条时不放配图，最后一条要点不再被「学会啦」盖在下面。
                            if (learnVisualKnown(s.visual) &&
                                !(compact &&
                                    s.type == 'keypoints' &&
                                    s.keyPoints.length > 4)) ...[
                              if (compact &&
                                  !learnVisualSelfSized(s.visual))
                                // 矮屏上静态配图等比收到 112 高，选项和按钮不再被推到底栏下面。
                                SizedBox(
                                  height: 112,
                                  child: FittedBox(
                                    child: SizedBox(
                                      width: box.maxWidth - 32,
                                      height: 140,
                                      child: LearnVisual(id: s.visual!, reveal: _revealFor(s)),
                                    ),
                                  ),
                                )
                              else
                                // MA-300：宽屏上配图不再拉成整行的大空框，限宽居中。
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 640,
                                    ),
                                    child: LearnVisual(id: s.visual!, reveal: _revealFor(s)),
                                  ),
                                ),
                              SizedBox(height: compact ? 8 : 16),
                            ],
                            if (_i == 0 && _explain != null) ..._filmTabs(),
                            if (_i == 0 && _explain != null)
                              // MA-300：宽屏上画面不再撑满整行（原来 1905 宽时画面 510 高，
                              // 播放/重看按钮被挤到 1100 以下），按宽度定高，画面 16:9 加控件刚好放下。
                              Center(
                                child: SizedBox(
                                  key: const Key('learn-explain'),
                                  width: math.min(box.maxWidth - 32, 480.0),
                                  height: math.max(
                                    420.0,
                                    math.min(box.maxWidth - 32, 480.0) *
                                            9 /
                                            16 +
                                        190,
                                  ),
                                  child: ExplainPlayer(
                                    lesson: _shownExplain,
                                            key: ValueKey('learn-explain-film-$_film'),
                                    backendFactory:
                                        widget.explainBackendFactory,
                                  ),
                                ),
                              ),
                            if (s.type == 'demo' &&
                                !learnVisualSelfSized(s.visual))
                              _demo(),
                            if (s.type == 'check' && s.check != null)
                              _check(s.check!),
                            if (s.type == 'keypoints')
                              for (final k in s.keyPoints)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    '• $k',
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                if (!wide) return main;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: main),
                    SizedBox(
                      width: 380,
                      child: box.maxHeight >= 500
                          // 高度够：路线卡固定，本单元课表占剩余高度、卡内滚动并滚到当前课。
                          ? Builder(builder: (_) {
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => _scrollLessonIntoView(),
                              );
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                                child: _sidePanel(total, fillHeight: true),
                              );
                            })
                          : SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                              child: _sidePanel(total),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (widget.onBackToQuestion != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: LxButton.secondary(
                key: const Key('learn-back-to-question'),
                label: '回到刚才那题',
                onPressed: widget.onBackToQuestion,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _last && _i > 0
                // MA-200：末屏「学会啦，收进知识卡册」较长，和「上一屏」并排在 360 宽放不下
                // 会被截成「学会啦，收…」：改成两行，主按钮占满一行。
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LxButton.primary(
                        key: const Key('learn-next'),
                        label: '学会啦，收进知识卡册',
                        onPressed: _canNext ? _next : null,
                      ),
                      const SizedBox(height: 8),
                      LxButton.secondary(
                        key: const Key('learn-prev'),
                        label: '上一屏',
                        onPressed: () => _go(_i - 1),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      if (_i > 0)
                        LxButton.secondary(
                          key: const Key('learn-prev'),
                          label: '上一屏',
                          expand: false,
                          onPressed: () => _go(_i - 1),
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: LxButton.primary(
                            key: const Key('learn-next'),
                            label: _last ? '学会啦，收进知识卡册' : '下一屏',
                            expand: false,
                            onPressed: _canNext ? _next : null,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// 正文：超过 80 字的长段按句号分成几行（每句一行），三年级学生不用面对一整面字墙；
  /// 朗读仍读原文。短文字保持一段。
  Widget _screenText(String text, bool compact) {
    final style = TextStyle(
      fontSize: compact ? 19 : 22,
      height: compact ? 1.45 : 1.6,
    );
    if (text.length <= 80) return Text(text, style: style);
    final parts = RegExp(r'[^。]+。?')
        .allMatches(text)
        .map((m) => m.group(0)!.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.length < 3) return Text(text, style: style);
    return Column(
      key: const Key('learn-text-paragraphs'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in parts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(p, style: style),
          ),
      ],
    );
  }

  Widget _speakerButton(bool compact) => IconButton(
    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
    key: const Key('learn-speaker'),
    tooltip: '朗读这一屏',
    icon: const Icon(Icons.volume_up),
    onPressed: _readAloud,
  );

  /// 「动手试一试」屏的配图随「动一动」一步步画出来，不先把答案摆出来；其他屏整幅都画。
  double? _revealFor(LearnScreen s) {
    if (s.type != 'demo') return null;
    if (s.demoKind == 'steps' && s.demoSteps.isNotEmpty) {
      return (_stepsShown / s.demoSteps.length).clamp(0.0, 1.0);
    }
    return _demoDone ? 1.0 : 0.0;
  }

  // 可操作演示：学生点「动一动」改变画面状态；按 demoKind 接入具体组件由 MA-46-e 完成。
  Widget _demo() {
    // 「steps」演示自带逐步文字，不套本课的固定画面（7-5 同课既有连线画面又有文字演示，MA-222）。
    final lessonFrames = _s.demoKind == 'steps'
        ? null
        : demoFramesFor(widget.lesson.lessonId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _demoDone ? '你已经动手试过啦。' : '点一点，亲手试一试。',
          key: const Key('learn-demo-state'),
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 8),
        if (lessonFrames case final frames?) ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _framesStep++;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          DemoFramesDemo(frames: frames, step: _framesStep),
        ] else if (_s.demoKind == 'blocks') ...[
          Center(child: BlockScene(heights: _heights, side: 36)),
          const SizedBox(height: 8),
          const Text('点下面的格子，给那一格加一块（满 3 块后清空）。'),
          for (var r = 0; r < 3; r++)
            Row(
              children: [
                for (var c = 0; c < 3; c++)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: LxButton.secondary(
                      key: Key('learn-cell-$r-$c'),
                      label: '${_heights[r][c]}',
                      expand: false,
                      onPressed: () => setState(() {
                        _heights[r][c] = (_heights[r][c] + 1) % 4;
                        _demoDone = true;
                      }),
                    ),
                  ),
              ],
            ),
        ] else if (_s.demoKind == 'ruler') ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _rulerZoomed = !_rulerZoomed;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          RulerDemo(zoomed: _rulerZoomed),
        ] else if (_s.demoKind == 'angle') ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _angleStep = (_angleStep + 1) % 3;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          AngleDemo(step: _angleStep),
        ] else if (_s.demoKind == 'scale' || _s.demoKind == 'weigh') ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _scaleStep++;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          ScaleDemo(step: _scaleStep, weigh: _s.demoKind == 'weigh'),
        ] else if (_s.demoKind == 'fraction') ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _fractionStep++;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          FractionDemo(step: _fractionStep),
        ] else if (_s.demoKind == 'steps' && _s.demoSteps.isNotEmpty) ...[
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() {
              _stepsShown = _stepsShown >= _s.demoSteps.length
                  ? 1
                  : _stepsShown + 1;
              _demoDone = true;
            }),
          ),
          const SizedBox(height: 8),
          StepsDemo(steps: _s.demoSteps, shown: _stepsShown),
        ] else
          LxButton.secondary(
            key: const Key('learn-demo-act'),
            label: '动一动',
            expand: false,
            onPressed: () => setState(() => _demoDone = true),
          ),
      ],
    );
  }

  /// 小检查选项：答对带 ✓（绿）；答错点的那项带 ✗ 并描红，同时把正确项标 ✓，
  /// 不只靠颜色分辨（MA-301）。
  Widget _checkOption(LearnCheck c, int i, String o, bool wrong) {
    final picked = _picked == i;
    final isAnswer = i == c.answer;
    final mark = picked && !isAnswer
        ? '✗ '
        : ((picked && isAnswer) || (wrong && isAnswer))
        ? '✓ '
        : '';
    final tile = ChoiceTile(
      key: Key('learn-option-$i'),
      subject: 'math',
      label: '$mark$o',
      state: picked
          ? (isAnswer ? ChoiceState.correct : ChoiceState.selected)
          : (wrong && isAnswer ? ChoiceState.correct : ChoiceState.normal),
      onTap: () => setState(() => _picked = i),
    );
    if (picked && !isAnswer) {
      return DecoratedBox(
        key: Key('learn-option-wrong-$i'),
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD64545), width: 2),
        ),
        child: tile,
      );
    }
    return tile;
  }

  Widget _check(LearnCheck c) {
    final wrong = _picked != null && _picked != c.answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.stem, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        for (final (i, o) in c.options.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _checkOption(c, i, o, wrong),
          ),
        // MA-173：反馈位固定高度，答对/答错出现时上面的题和选项不位移。
        SizedBox(
          height: 96,
          child: _picked == c.answer
              ? const MathEnsureVisible(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text('对啦！', key: Key('learn-check-ok')),
                  ),
                )
              : wrong
              ? MathEnsureVisible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '再看一遍这一屏的讲解就清楚啦。',
                        key: Key('learn-check-hint'),
                      ),
                      LxButton.secondary(
                        key: const Key('learn-replay'),
                        label: '回到学习',
                        expand: false,
                        onPressed: () => _go(c.replayScreen),
                      ),
                    ],
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

/// 知识卡册：每学完一课得一张「本课要点」卡。
class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({super.key, required this.cards});

  /// 只含已学完的课。
  final List<({String title, List<String> points})> cards;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: mathAppBar('知识卡册'),
      body: MathContentWidth(
        child: cards.isEmpty
            ? const LxEmptyState(
                key: Key('album-empty'),
                message: '学完一课，就能收到一张知识卡。',
              )
            : ListView(
                key: const Key('album-list'),
                padding: const EdgeInsets.all(16),
                children: [
                  for (final c in cards)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: LxCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            for (final p in c.points)
                              Text(
                                '• $p',
                                style: const TextStyle(fontSize: 16),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// 「学」页一屏要朗读的文字（浏览器朗读与配音清单共用，改这里要同步 scripts/narration/export_narration.py）：
/// 小检查屏只念屏标题和题干，不念选项（选项在页面上每次进入会洗牌，念出来的「选项 1」会和屏幕对不上）；
/// 本课要点屏把每一条念出来；其余屏念屏文。多段之间用句号接，题干自带的「？」「！」后不再补句号。
String mathLearnSpeechText(LearnScreen s) {
  final parts = <String>[s.text];
  final c = s.check;
  if (s.type == 'check' && c != null) parts.add(c.stem);
  if (s.type == 'keypoints') parts.addAll(s.keyPoints);
  return parts.join('。').replaceAll('？。', '？').replaceAll('！。', '！');
}
