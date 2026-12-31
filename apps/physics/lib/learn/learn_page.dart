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
    this.chapter,
    this.lessonNo,
    this.speaker,
  });

  /// 本课所在章、节序号（从 1 起）：宽屏右栏据此列出本章课表；缺省则不列。
  final int? chapter;
  final int? lessonNo;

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

  static const _typeLabels = {
    LearnScreenType.phenomenon: '看现象',
    LearnScreenType.sim: '动手试',
    LearnScreenType.card: '想一想',
    LearnScreenType.check: '小检查',
    LearnScreenType.keypoints: '本课要点',
  };

  /// 右栏「这一课怎么学」里每一屏的名字：类型 + 该屏主题（演示/动手屏的标题、取不到就取文字前半句），
  /// 同名再加编号，四个「想一想」也分得清。
  String _screenTitle(int k) {
    final screens = widget.lesson.screens;
    final s = screens[k];
    final base = _typeLabels[s.type] ?? '';
    if (s.type != LearnScreenType.card && s.type != LearnScreenType.sim) {
      return base;
    }
    String? sub;
    final label = s.visual?.data['label'];
    if (label is String && label.trim().isNotEmpty) sub = label.trim();
    sub ??= s.text.split(RegExp(r'[。，,：:；;？?！!]')).first.trim();
    if (sub.length > 12) sub = '${sub.substring(0, 12)}…';
    final dup = [
      for (var j = 0; j < screens.length; j++)
        if (_typeLabels[screens[j].type] == base) j,
    ];
    final n = dup.length > 1 ? '${dup.indexOf(k) + 1}' : '';
    return sub.isEmpty ? '$base$n' : '$base$n·$sub';
  }

  /// 气泡里的话（角色讲的那一句）：检查屏是题干，要点屏是标题，其余是本屏文字。
  String _bubble(LearnScreen s, LearnTexts tx) => switch (s.type) {
    LearnScreenType.check => s.check!.stem,
    LearnScreenType.keypoints => tx['keypointsTitle'],
    _ => s.text,
  };

  Widget? _figureOf(LearnScreen s) => s.figure == null
      ? null
      : isCodeFigure(s.figure)
      // 代码画的图（尺子、读数台）要自己的高度：框不够高时在框里滚，不溢出。
      ? SingleChildScrollView(
          child: KeyedSubtree(
            key: ValueKey('learn-figure-$_i'),
            child: learnCodeFigure(s.figure!),
          ),
        )
      : SvgPicture.asset(
          '${PhysicsCatalog.current.root}${s.figure}',
          key: ValueKey('learn-figure-$_i'),
          fit: BoxFit.contain,
          placeholderBuilder: (_) => const SizedBox.shrink(),
        );

  Widget? _visualOf(LearnScreen s) {
    final v = s.visual;
    if (v == null) return null;
    return v.template == ExplainTemplates.stepThrough
        ? _LearnStepList(key: ValueKey('learn-visual-$_i'), data: v.data)
        : ExplainDemoView(key: ValueKey('learn-visual-$_i'), spec: v);
  }

  Widget _speakerButton() => IconButton(
    // 点击区 ≥ 44：矮屏也不再用紧凑密度缩到 40。
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    key: const Key('learn-speaker'),
    tooltip: '朗读这一屏',
    icon: const Icon(Icons.volume_up),
    onPressed: _readAloud,
  );

  Widget _speakerRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Align(alignment: Alignment.centerLeft, child: _speakerButton()),
      if (_speakerHint)
        const Text('这台设备暂时不能朗读，请自己读一读。', key: Key('learn-speaker-hint')),
    ],
  );

  /// 角色：讲解屏是陈老师，动手屏是紫萱拿着器材；没有图退回乐乐。
  Widget _character(LearnScreen s) =>
      SceneAssets.character(
        s.type == LearnScreenType.sim ? 'ph_zixuan_hand' : 'ph_chen_explain',
      ) ??
      const Mascot(MascotPose.think);

  /// 本课情景大图（没有课图退回本章场景图）；不知道是哪一课就不画。
  Widget? _lessonScene({double? height}) {
    final ch = widget.chapter;
    final no = widget.lessonNo;
    if (ch == null || no == null) return null;
    // 本屏自带情景图时不再重复画一张。
    if (widget.lesson.screens[_i].scene != null) return null;
    final img = SceneAssets.lessonOrUnit('physics', ch, no);
    if (img == null) return null;
    return ClipRRect(
      key: const Key('learn-lesson-scene'),
      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
      child: height == null
          ? AspectRatio(aspectRatio: 960 / 400, child: img)
          : SizedBox(height: height, width: double.infinity, child: img),
    );
  }

  /// 纯文字屏（没有图、演示、选项）：角色在上、大字居中，整屏不留上重下空。
  bool _textOnly(LearnScreen s) =>
      s.figure == null &&
      s.visual == null &&
      (s.type == LearnScreenType.phenomenon ||
          (s.type == LearnScreenType.card && s.formula == null)) &&
      !(_i == 0 && widget.explain != null);

  Widget _textOnlyStage(LearnScreen s, {required bool compact}) => DecoratedBox(
    key: const Key('learn-stage'),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: compact ? 64 : 96,
              height: compact ? 64 : 96,
              child: ExcludeSemantics(child: _character(s)),
            ),
            const SizedBox(height: 12),
            Text(
              s.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: compact ? 18 : 24, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );

  /// 同屏版（宽屏、高度够）：气泡 + 图 + 演示都在舞台卡里不滚动，按钮在页底。
  /// 图与演示并排，各自占一半；检查屏的选项放在舞台下半，过高时只在选项区内部滚动。
  Widget _fitStage(LearnScreen s, LearnTexts tx) {
    if (_textOnly(s)) {
      return Stack(
        children: [
          Positioned.fill(child: _textOnlyStage(s, compact: false)),
          Positioned(top: 4, left: 4, child: _speakerButton()),
        ],
      );
    }
    final fig = _figureOf(s);
    final vis = _visualOf(s);
    final det = _details(s, tx, false);
    final hasDet =
        s.type == LearnScreenType.check ||
        s.type == LearnScreenType.keypoints ||
        (s.type == LearnScreenType.card && s.formula != null);
    return StageCard(
      key: const Key('learn-stage'),
      bubble: _bubble(s, tx),
      bubbleBeside: true,
      characterSize: 88,
      sceneFlex: 1,
      contentFlex: 1,
      colors: const [Color(0xFFE3F0FF), Color(0xFFCFE4FF)],
      scene: _character(s),
      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          Widget? hero;
          final ex = _i == 0 ? widget.explain : null;
          if (ex != null) {
            // 第一屏有本课讲解：左边小图 + 演示，右边讲解（视频或文字讲解），仍同屏不滚动整页。
            hero = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 图占上半、演示占下半，左侧不留空；演示放不下时在自己的区域里滚动，不被裁掉。
                      if (fig != null) Expanded(flex: 3, child: fig),
                      if (vis != null)
                        Expanded(
                          flex: 4,
                          child: _BarScroll(child: Center(child: vis)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 6,
                  child: _BarScroll(
                    child: ExplainPlayer(
                      key: const Key('learn-explain'),
                      lesson: ex,
                      backendFactory:
                          widget.explainBackendFactory ??
                          VideoPlayerStoryFilmBackend.new,
                    ),
                  ),
                ),
              ],
            );
          } else if (fig != null && vis != null) {
            hero = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: fig),
                const SizedBox(width: 16),
                Expanded(
                  child: SingleChildScrollView(child: Center(child: vis)),
                ),
              ],
            );
          } else if (fig != null) {
            hero = fig;
          } else if (vis != null) {
            hero = SingleChildScrollView(child: Center(child: vis));
          }
          // 本屏有情景图：放在示意图上方，高度不超过舞台的三成，其余仍同屏。
          if (s.scene != null) {
            hero = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: c.maxHeight * 0.3),
                  child: Center(
                    child: KeyedSubtree(
                      key: ValueKey('learn-scene-$_i'),
                      child: learnScene(s.scene!),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (hero != null) Expanded(child: hero),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _speakerRow(),
              if (hero != null) Expanded(child: hero),
              if (hasDet)
                hero == null
                    ? Expanded(child: SingleChildScrollView(child: det))
                    : ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: (c.maxHeight * 0.55).clamp(120, 9999),
                        ),
                        child: SingleChildScrollView(child: det),
                      ),
              if (!hasDet && hero == null) const Spacer(),
            ],
          );
        },
      ),
    );
  }

  /// 其余情况（手机、矮屏、动手屏、有讲解视频）：舞台卡随内容长高，整页可滚动。
  Widget _scrollStage(
    LearnScreen s,
    LearnTexts tx, {
    required bool compact,
    required double minHeight,
  }) {
    if (_textOnly(s)) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: IntrinsicHeight(child: _textOnlyStage(s, compact: compact)),
      );
    }
    final fig = _figureOf(s);
    final vis = _visualOf(s);
    return StageCard(
      key: const Key('learn-stage'),
      bubble: _bubble(s, tx),
      bubbleBeside: true,
      characterSize: compact ? 52 : 96,
      bubbleFontSize: compact ? 16 : 18,
      colors: const [Color(0xFFE3F0FF), Color(0xFFCFE4FF)],
      scene: _character(s),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.scene != null) ...[
            KeyedSubtree(
              key: ValueKey('learn-scene-$_i'),
              child: learnScene(s.scene!),
            ),
            const SizedBox(height: 12),
          ],
          if (fig != null && !(compact && s.type == LearnScreenType.check)) ...[
            isCodeFigure(s.figure)
                ? fig
                : SizedBox(height: compact ? 104 : 160, child: fig),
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
          _details(s, tx, compact),
          if (vis != null) ...[const SizedBox(height: 16), vis],
        ],
      ),
    );
  }

  /// 宽屏右栏：本课目标、本课 N 屏路线、本章课表（高亮当前课）。
  Widget _sidePanel(LearnTexts tx) {
    final color = LxColors.subjectColor('physics');
    final goal = widget.lesson.goal ?? '';
    final total = widget.lesson.screens.length;
    final ch = widget.chapter;
    List<String> lessons = const [];
    String chapterTitle = '';
    if (ch != null) {
      try {
        final u = PhysicsCatalog.current.unit(ch);
        lessons = [for (final l in u.lessons) l.title];
        chapterTitle = u.title;
      } catch (_) {
        lessons = const [];
      }
    }
    return Column(
      key: const Key('learn-side'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_lessonScene() case final scene?) ...[
          scene,
          const SizedBox(height: 12),
        ],
        if (goal.isNotEmpty) ...[
          Container(
            key: const Key('learn-goal-side'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LxColors.subjectGradient('physics'),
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
          const SizedBox(height: 14),
        ],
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
                                    ? LxColors.subjectTint('physics')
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
                      Expanded(
                        child: Text(
                          _screenTitle(k),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: k == _i
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: LxColors.text,
                          ),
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
          LxCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$chapterTitle · ${lessons.length} 节',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                for (var l = 0; l < lessons.length; l++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          l + 1 == widget.lessonNo
                              ? Icons.play_circle_fill_rounded
                              : Icons.circle_outlined,
                          size: 20,
                          color: l + 1 == widget.lessonNo
                              ? color
                              : LxColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            lessons[l],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: l + 1 == widget.lessonNo
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// 整页滚动版的顶行：左边本课目标（只在第一屏、窄屏），右边朗读按钮；朗读提示在其下。
  /// 朗读放在舞台卡外面，气泡再长它也不会被挤到屏外。
  Widget _topBar({required bool showGoal, bool withScene = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (withScene && _i == 0) ...[
          if (_lessonScene(height: 96) case final scene?) scene,
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: showGoal
                  ? Text(
                      widget.lesson.goal!,
                      key: const Key('learn-goal'),
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            _speakerButton(),
          ],
        ),
        if (_speakerHint)
          const Text('这台设备暂时不能朗读，请自己读一读。', key: Key('learn-speaker-hint')),
      ],
    ),
  );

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
    final hasGoal = _i == 0 && widget.lesson.goal != null;
    return LessonScaffold(
      subject: 'physics',
      // 页头标题用课名；「第 N / M 屏」只在页头进度处出现一次。
      title: widget.title,
      phase: 0,
      step: _i + 1,
      total: total,
      stepUnit: '屏',
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: widget.lesson.lessonId,
        kind: FeedbackTargetKind.video,
        unit: widget.lesson.lessonId.split('-').first,
        lesson: widget.lesson.lessonId,
        // 第几屏：服务端标识只收字母数字和 _.:-，不能带 #。
        sceneId: () => '${widget.lesson.lessonId}:s${_i + 1}',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                // 矮视口（360×640 手机）：缩小配图与字号，检查屏不放配图（PH-IN-177）。
                final compact = c.maxHeight < 420;
                final wide = c.maxWidth >= 960;
                // 宽屏且高度够、本屏不是动手屏/讲解屏：题目、图、按钮同屏不滚动。
                final fit =
                    wide &&
                    c.maxHeight >= 470 &&
                    s.type != LearnScreenType.sim &&
                    // 气泡话太长（>120 字）时同屏放不下，退回整页可滚动。
                    _bubble(s, tx).length <= 120;
                final Widget main;
                if (fit) {
                  main = Column(
                    key: const Key('learn-screen'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_replayHint)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            tx['replayHint'],
                            key: const Key('learn-replay-hint'),
                          ),
                        ),
                      Expanded(child: _fitStage(s, tx)),
                    ],
                  );
                } else {
                  main = Scrollbar(
                    controller: _scroll,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      key: const Key('learn-screen'),
                      controller: _scroll,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _topBar(showGoal: !wide && hasGoal, withScene: !wide),
                          if (_replayHint)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                tx['replayHint'],
                                key: const Key('learn-replay-hint'),
                              ),
                            ),
                          _scrollStage(
                            s,
                            tx,
                            compact: compact,
                            minHeight: c.maxHeight - 60,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (!wide) return main;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: main),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 380,
                      child: SingleChildScrollView(child: _sidePanel(tx)),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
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

  /// 舞台里气泡以外的内容：检查屏选项、要点列表、公式、动手屏模拟。
  Widget _details(LearnScreen s, LearnTexts tx, bool compact) {
    switch (s.type) {
      case LearnScreenType.check:
        final c = s.check!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            for (final p in s.keyPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• $p',
                  style: TextStyle(fontSize: compact ? 16 : 18, height: 1.45),
                ),
              ),
            const SizedBox(height: 6),
            Text(tx['cardEarned'], key: const Key('learn-card-earned')),
          ],
        );
      case LearnScreenType.card:
        return s.formula == null
            ? const SizedBox.shrink()
            : Text(
                s.formula!,
                key: const Key('learn-formula'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compact ? 24 : 28,
                  fontWeight: FontWeight.bold,
                ),
              );
      case LearnScreenType.sim:
        final id = s.simId;
        final b = widget.simBuilder;
        if (id == 'ch01_observation') return const _Ch01SimEmbed();
        if (id != null && b != null) {
          return LxButton.primary(
            key: const Key('learn-open-sim'),
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => b(id))),
            label: tx['trySim'],
          );
        }
        if (id != null)
          return LearnSimView(key: ValueKey('sim-$_i'), simId: id);
        return const SizedBox.shrink();
      case LearnScreenType.phenomenon:
        return const SizedBox.shrink();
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

/// 自带滚动控制器的竖向滚动区（常显滚动条），内容放不下时在自己的区域里滚动，不被裁掉。
class _BarScroll extends StatefulWidget {
  const _BarScroll({required this.child});
  final Widget child;

  @override
  State<_BarScroll> createState() => _BarScrollState();
}

class _BarScrollState extends State<_BarScroll> {
  final _c = ScrollController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _c,
    thumbVisibility: true,
    child: SingleChildScrollView(controller: _c, child: widget.child),
  );
}
