import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/explain/explain_player.dart';
import 'package:shared/story_film/story_film.dart';
import 'package:shared/story_film/story_film_video_backend.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_catalog.dart';
import '../../content/lessons.dart';
import '../../learn/learn_data.dart';
import '../../learn/learn_progress.dart';
import '../../learn/learn_speaker.dart';
import '../u1_safety/heat_tube_animation.dart';
import '../u1_safety/u1_safety_page.dart';
import '../unit_animation/unit_animation.dart';
import '../chem_svg.dart';
import '../unit_story_page.dart' show chemistryStoryFilmBackendOverride;
import '../report_entry.dart';
import 'figures/figure_registry.dart';
import 'lesson_stage.dart';

/// 学页每屏的视觉（C-IN-101）：动画、可操作演示或本课配图，不留纯文字屏。
enum LearnVisual { animation, labdemo, illustration }

LearnVisual learnVisualOf(LearnScreen s) {
  if (s.type == LearnScreenType.phenomenon &&
      chemistryCatalog.animationByKey(s.animKey) != null) {
    return LearnVisual.animation;
  }
  if (s.type == LearnScreenType.labdemo && s.labId == 'u1_safety') {
    return LearnVisual.labdemo;
  }
  return LearnVisual.illustration;
}

/// 学习关播放页（C-IN-12）：一屏一件事，可上一屏、可重看、可随时退出（位置自动保存）。
/// 小检查不计分；答错只回看对应屏，不出失败画面。看完「本课题要点」后收入知识卡册。
class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    required this.lesson,
    required this.title,
    required this.progress,
    this.startAt,
    this.onLearned,
    this.explain,
    this.speaker,
  });

  /// 朗读（C-IN-101）：缺省用设备朗读；测试可注入。
  final LearnSpeaker? speaker;

  /// 本课讲解（C-IN-37）；缺省不显示。缺片时播放器显示文字讲解兜底。
  final ExplainLesson? explain;

  final LearnLesson lesson;
  final String title;
  final LearnProgress progress;

  /// 指定起始屏（练习页「回到学习」）；null 时从上次位置继续。
  final int? startAt;
  final VoidCallback? onLearned;

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _index;
  int? _picked;

  /// 第一屏的「讲明白」讲解卡：默认折成一条，点开才展开（保证题目/角色/按钮同屏）。
  // 讲解默认展开（总监规则：课页讲解不折起来）。
  bool _explainOpen = true;

  /// 第一次就答对的小检查数。
  int _checksRight = 0;
  final Set<int> _checked = {};

  /// 最终答对的小检查（含回看后答对的）。
  final Set<int> _solved = {};
  VideoPlayerStoryFilmBackend? _video;
  late final LearnSpeaker _speaker = widget.speaker ?? createDeviceSpeaker();

  List<LearnScreen> get _screens => widget.lesson.screens;
  LearnScreen get _screen => _screens[_index];

  @override
  void initState() {
    super.initState();
    final start =
        widget.startAt ?? widget.progress.positionOf(widget.lesson.shortId);
    _index = start.clamp(0, _screens.length - 1);
  }

  void _go(int i) {
    setState(() {
      _index = i.clamp(0, _screens.length - 1);
      _picked = null;
    });
    widget.progress.savePosition(widget.lesson.shortId, _index);
  }

  Future<void> _finish() async {
    await widget.progress.markLearned(widget.lesson.shortId);
    widget.onLearned?.call();
    if (mounted) Navigator.of(context).maybePop();
  }

  StoryFilmBackend _makeBackend() {
    final o = chemistryStoryFilmBackendOverride;
    if (o != null) return o();
    return _video = VideoPlayerStoryFilmBackend();
  }

  @override
  void dispose() {
    _speaker.stop();
    super.dispose();
  }

  /// 朗读喇叭：设备无朗读能力时隐藏（不假装在读）。
  Widget _speak(String text, {Key? key}) => SpeakButton(
    key: key,
    onSpeak: _speaker.supported ? () async => _speaker.speak(text) : null,
  );

  Widget _explainFold(ExplainLesson e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: LxCard(
            key: const Key('learn-explain-toggle'),
            onTap: () => setState(() => _explainOpen = !_explainOpen),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_rounded, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _explainOpen ? '收起讲解' : '展开讲解',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  Icon(
                    _explainOpen
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_explainOpen) _explainCard(e),
      ],
    );
  }

  Widget _explainCard(ExplainLesson e) {
    // 「演示」一段改成对演示的一句操作提示（C-IN-101）。
    final script = e.demo == null
        ? e.script
        : ExplainScript(
            what: e.script.what,
            why: e.script.why,
            demo: '点下面的演示，一步一步看变化。',
          );
    final lesson = ExplainLesson(
      lessonId: e.lessonId,
      title: '讲明白：${widget.title}',
      script: script,
      clips: e.clips,
      demo: e.demo,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LxCard(
        key: const Key('learn-explain'),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: _speak(
                '${script.what}。${script.why}。${script.demo}',
                key: const Key('learn-explain-speak'),
              ),
            ),
            if (_video != null) _video!.buildView(),
            ExplainPlayer(
              lesson: lesson,
              backendFactory: _makeBackend,
              // 与底部固定的「上一屏/下一屏」区分（窄屏实测两排按钮叠在一起易点错）。
              stepPrevLabel: '上一小步',
              stepNextLabel: '下一小步',
            ),
            ..._lessonDemoLink(),
          ],
        ),
      ),
    );
  }

  /// 「演示」换成本课已有的实验台小演示（C-IN-101）：本课有可操作演示屏就给入口。
  List<Widget> _lessonDemoLink() {
    final hasLab = _screens.any(
      (x) => x.type == LearnScreenType.labdemo && x.labId == 'u1_safety',
    );
    if (!hasLab) return const [];
    return [
      const SizedBox(height: 8),
      LxButton.secondary(
        key: const Key('learn-explain-open-labdemo'),
        label: '去实验台点一点',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const U1SafetyPage())),
      ),
    ];
  }

  static const _typeLabels = {
    LearnScreenType.phenomenon: '看现象',
    LearnScreenType.labdemo: '动手试',
    LearnScreenType.card: '讲一讲',
    LearnScreenType.check: '小检查',
    LearnScreenType.keypoints: '本课题要点',
  };

  /// 本课所在单元序号（shortId 形如 u02.l2）。
  int? get _unitNo {
    final m = RegExp(r'^u0?(\d+)\.').firstMatch(widget.lesson.shortId);
    return m == null ? null : int.parse(m.group(1)!);
  }

  /// 宽屏右栏：本课目标、本课路线（N 屏）、本单元课表（高亮当前课）。
  Widget _sidePanel() {
    final color = LxColors.subjectColor('chemistry');
    final goal = widget.lesson.goal ?? '';
    final unit = _unitNo;
    final lessons = unit == null
        ? const <ChemistryLesson>[]
        : lessonsOfUnit(unit);
    final total = _screens.length;
    return Column(
      key: const Key('learn-side'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (goal.isNotEmpty) ...[
          Container(
            key: const Key('learn-goal-side'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LxColors.subjectGradient('chemistry'),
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
                    fontSize: 17,
                    height: 1.45,
                    fontWeight: FontWeight.w800,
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
              if (total > 8) ...[
                // 屏数多时只画一排小圆点，当前屏写出名称，右栏不被撑长。
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var k = 0; k < total; k++)
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: k == _index
                              ? color
                              : (k < _index
                                    ? LxColors.subjectTint('chemistry')
                                    : const Color(0xFFEEF1F8)),
                        ),
                        child: Text(
                          '${k + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: k == _index ? Colors.white : color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '现在：${_typeLabels[_screen.type] ?? ''}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              ] else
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
                            color: k == _index
                                ? color
                                : (k < _index
                                      ? LxColors.subjectTint('chemistry')
                                      : const Color(0xFFEEF1F8)),
                          ),
                          child: Text(
                            '${k + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: k == _index ? Colors.white : color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _typeLabels[_screens[k].type] ?? '',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: k == _index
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
          LxCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '第 $unit 单元 · ${lessons.length} 课',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                for (final l in lessons)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          l.id == widget.lesson.shortId
                              ? Icons.play_circle_fill_rounded
                              : (widget.progress.isLearned(l.id)
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined),
                          size: 20,
                          color: l.id == widget.lesson.shortId
                              ? color
                              : (widget.progress.isLearned(l.id)
                                    ? color
                                    : LxColors.textSecondary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: l.id == widget.lesson.shortId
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

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: widget.title,
      report: ChemReportButton(
        targetId: widget.title,
        lesson: widget.lesson.lessonId,
        sceneId: 'learn-${_index + 1}',
      ),
      phase: 0,
      step: _index + 1,
      total: _screens.length,
      // 进度只在页头画一处「第 N / M 屏」（C-IN-120 ④），正文不再重复。
      stepUnit: '屏',
      onClose: () => Navigator.of(context).maybePop(),
      // 版心由 LessonScaffold 提供（S-65-a）。
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 960;
          final main = _mainList(wide: wide);
          return Column(
            children: [
              Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: main),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: 340,
                            child: SingleChildScrollView(child: _sidePanel()),
                          ),
                        ],
                      )
                    : main,
              ),
              // 导航固定在底部，不随讲解内容滚出屏幕（C-IN-100）。
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _nav(centered: wide),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _mainList({required bool wide}) {
    final explain = widget.explain;
    return ListView(
      children: [
        // 先放情景舞台（题目、图、按钮同屏），讲解卡排在舞台下面。

        // 窄屏目标放在上面；宽屏放右栏。
        if (!wide && _index == 0 && widget.lesson.goal != null) ...[
          LxCard(
            key: const Key('learn-goal'),
            color: LxColors.correctBg,
            padding: const EdgeInsets.all(12),
            child: Text(
              widget.lesson.goal!,
              style: const TextStyle(color: LxColors.text),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_screen.safety != null) ...[
          LxCard(
            key: const Key('learn-safety'),
            color: LxColors.explainBg,
            padding: const EdgeInsets.all(12),
            child: Text(
              '安全提示：${_screen.safety}',
              style: const TextStyle(color: LxColors.text),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _stage(wide: wide),
        const SizedBox(height: 16),
        if (_index == 0 && explain != null) _explainFold(explain),
      ],
    );
  }

  /// 情景舞台：陈老师/若晴（SceneAssets 角色）与气泡并排，下面是动画、配图、选项。
  Widget _stage({required bool wide}) {
    final s = _screen;
    final isCheck = s.type == LearnScreenType.check;
    final isKey = s.type == LearnScreenType.keypoints;
    final bubble = isCheck
        ? s.check!.stem
        : isKey
        ? '本课题要点'
        : s.text;
    final speakText = isCheck
        ? s.check!.stem
        : isKey
        ? '本课题要点。${s.keyPoints.join('。')}'
        : s.text;
    return StageCard(
      key: const Key('learn-stage'),
      bubble: bubble,
      bubbleKey: (isCheck || isKey) ? null : const Key('learn-text'),
      bubbleBeside: true,
      characterSize: wide ? 128 : 72,
      colors: const [Color(0xFFE3F6E8), Color(0xFFCDEFD6)],
      scene:
          SceneAssets.character(isCheck ? 'ch_ruoqing' : 'ch_chen_beaker') ??
          const Mascot(MascotPose.think),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _speak(speakText, key: const Key('learn-speak')),
          ),
          ..._body(),
        ],
      ),
    );
  }

  // 实验演示框的高度：手机窄屏上按钮会折成多行，多留高度，避免内容溢出被切。
  double _labHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 420 ? 560 : 450;

  /// 本屏该放的舞台模式；不放舞台返回 null。
  StageMode? _stageMode() {
    final id = widget.lesson.shortId;
    if (widget.explain != null) return null;
    if (kStageDiagramScreen.contains(id)) {
      // 只用不带动画的屏（动画屏已经很满）：第一个放情景图，第二个放示意图；只有一个就放示意图
      final plain = [
        for (var i = 0; i < _screens.length; i++)
          if (!(_screens[i].type == LearnScreenType.phenomenon &&
              chemistryCatalog.animationByKey(_screens[i].animKey) != null))
            i,
      ];
      if (plain.length >= 2) {
        if (_index == plain[0]) return StageMode.scene;
        if (_index == plain[1]) return StageMode.diagram;
      } else if (plain.length == 1 && _index == plain[0]) {
        return StageMode.diagram;
      }
      return null;
    }
    if (_index == 0 &&
        learnVisualOf(_screen) == LearnVisual.illustration &&
        (kStageApparatus.containsKey(id) || kStageScene.containsKey(id))) {
      return StageMode.full;
    }
    return null;
  }

  List<Widget> _body() {
    final s = _screen;
    final spec = chemistryCatalog.animationByKey(s.animKey);
    return [
      if (spec != null && s.type == LearnScreenType.phenomenon)
        // 动画框按内容自然高度，不再写死高度：字幕、安全提示一长就会溢出（两种屏幕实测）。
        UnitAnimation(
          key: ValueKey('anim-$_index'),
          spec: spec,
          embedded: true,
        ),
      if (s.type == LearnScreenType.labdemo && s.labId == 'u1_safety')
        SizedBox(
          height: _labHeight(context),
          child: HeatTubeAnimation(
            key: ValueKey('lab-$_index'),
            embedded: true,
          ),
        ),
      // 没有动画的讲解屏补一张本课配图，下半屏不留空白（缺图回退学科主插画）。
      // 示意图单独占一屏的课：第一屏只放情景图，第二屏在渐变底上放示意图。
      if (screenFigureOf(context, widget.lesson.shortId, _index + 1)
          case final fig?)
        Padding(
          // 每屏一个 key：换屏时图的状态（滑块位置、选中的元素）不带到下一屏
          key: ValueKey('learn-figure-$_index'),
          padding: const EdgeInsets.only(bottom: 12),
          child: fig,
        )
      else if (_stageMode() case final mode?)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: ChemLessonStage(
              key: const Key('learn-stage'),
              lessonId: widget.lesson.shortId,
              mode: mode,
            ),
          ),
        )
      else if (learnVisualOf(s) == LearnVisual.illustration &&
          s.type != LearnScreenType.check &&
          s.type != LearnScreenType.keypoints &&
          !(_index == 0 && widget.explain != null))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ChemSvg(
            widget.lesson.illustrationAssetPath,
            key: const Key('learn-illustration'),
            size: 120,
          ),
        ),
      if (s.type == LearnScreenType.labdemo && s.labId == 'u1_safety') ...[
        const SizedBox(height: 12),
        LxButton.secondary(
          key: const Key('learn-open-labdemo'),
          label: '打开可操作演示',
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const U1SafetyPage())),
        ),
      ],
      if (s.type == LearnScreenType.check) ..._check(s.check!),
      if (s.type == LearnScreenType.keypoints) ...[
        for (var i = 0; i < s.keyPoints.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${i + 1}. ${s.keyPoints[i]}',
              key: Key('learn-keypoint-$i'),
              style: const TextStyle(fontSize: 18, color: LxColors.text),
            ),
          ),
        if (_checked.isNotEmpty)
          Text(
            // 答错后回看再答对的也算答对，只在末尾注明，避免「答对 0/1」与「已通过」互相矛盾。
            '本次学会了：小检查答对 ${_solved.length} / ${_checked.length}'
            '${_solved.length > _checksRight ? '（其中 ${_solved.length - _checksRight} 题是回看后答对）' : ''}',
            key: const Key('learn-summary'),
            style: const TextStyle(color: LxColors.text),
          ),
      ],
    ];
  }

  List<Widget> _check(LearnCheck c) {
    return [
      const SizedBox(height: 12),
      for (var i = 0; i < c.options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ChoiceTile(
            key: Key('learn-option-$i'),
            subject: 'chemistry',
            label: c.options[i],
            // 只标出所选的这一项：选对变绿，选错只描边，不直接亮出正确项，回看后再选。
            state: _picked != i
                ? ChoiceState.normal
                : i == c.answer
                ? ChoiceState.correct
                : ChoiceState.selected,
            onTap: _picked == i ? null : () => _pick(c, i),
          ),
        ),
      if (_picked != null && _picked != c.answer)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '再想想，我们回去再看一眼。',
              key: Key('learn-check-wrong'),
              style: TextStyle(color: LxColors.error),
            ),
            LxButton.secondary(
              key: const Key('learn-replay'),
              label: '回看对应的一屏',
              expand: false,
              onPressed: () => _go(c.replayScreen),
            ),
          ],
        ),
      if (_picked == c.answer)
        const Text(
          '答对了。',
          key: Key('learn-check-right'),
          style: TextStyle(color: LxColors.correct),
        ),
    ];
  }

  void _pick(LearnCheck c, int i) {
    setState(() {
      _picked = i;
      final first = _checked.add(_index);
      if (i == c.answer) {
        _solved.add(_index);
        if (first) _checksRight++;
      }
    });
  }

  Widget _nav({bool centered = false}) {
    final last = _index == _screens.length - 1;
    final needAnswer =
        _screen.type == LearnScreenType.check &&
        _picked != _screen.check!.answer;
    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        if (_index > 0)
          LxButton.secondary(
            key: const Key('learn-prev'),
            label: '上一屏',
            expand: false,
            onPressed: () => _go(_index - 1),
          ),
        if (centered) const SizedBox(width: 16) else const Spacer(),
        if (last)
          LxButton.primary(
            key: const Key('learn-finish'),
            label: '收入知识卡册',
            expand: false,
            onPressed: _finish,
          )
        else
          LxButton.primary(
            key: const Key('learn-next'),
            label: '下一屏',
            expand: false,
            onPressed: needAnswer ? null : () => _go(_index + 1),
          ),
      ],
    );
  }
}

/// 知识卡册：每学完一课得一张要点卡；[unitCards] 为本单元全部课。
class KnowledgeAlbumPage extends StatelessWidget {
  const KnowledgeAlbumPage({
    super.key,
    required this.lessons,
    required this.progress,
    required this.titleOf,
  });

  final List<LearnLesson> lessons;
  final LearnProgress progress;
  final String Function(String lessonShortId) titleOf;

  @override
  Widget build(BuildContext context) {
    final got = [
      for (final l in lessons)
        if (progress.isLearned(l.shortId)) l,
    ];
    return LessonScaffold(
      subject: 'chemistry',
      title: '知识卡册',
      report: ChemReportButton(targetId: '知识卡册'),
      phase: 0,
      showPhases: false,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '已收集 ${got.length} / ${lessons.length} 张',
            key: const Key('album-count'),
          ),
          for (final l in got)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LxCard(
                key: Key('album-card-${l.shortId}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleOf(l.shortId),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: LxColors.text,
                      ),
                    ),
                    for (final k in l.keyPoints)
                      Text(
                        '· $k',
                        style: const TextStyle(color: LxColors.text),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
