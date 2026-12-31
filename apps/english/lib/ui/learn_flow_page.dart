import 'dart:math' as math;

import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';

import 'package:flutter_svg/flutter_svg.dart';

import '../data/english_assets.dart';
import '../domain/learn_pictures.dart';
import '../domain/learn_script.dart';
import '../domain/phonics_split.dart';
import 'learn_figures.dart';
import 'lesson_scene_image.dart';
import 'phonics_split_view.dart';

/// 右栏「本单元课表」里的一课：课名与是否已学。
class LearnSideLesson {
  const LearnSideLesson(this.name, this.done);
  final String name;
  final bool done;
}

/// 学习关分屏播放（EN-T-244，设计 §1）：一屏只做一件事，可上一屏、下一屏、跳过。
/// 最后一屏是「本课要点」，点「学完了，去练习」回调 [onComplete] 并返回 true。
///
/// 版面（样板品质）：StageCard 情境舞台（青蛙与气泡并排、不盖图），图、词、按钮同屏；
/// 宽屏（≥960）右栏显示本课目标、本课路线与本单元课表；窄屏放不下才滚动，按钮固定在底部不盖内容。
class LearnFlowPage extends StatefulWidget {
  const LearnFlowPage({
    super.key,
    required this.script,
    this.onComplete,
    this.initialScreen = 0,
    this.title = '学习',
    this.unitLessons = const [],
    this.currentLesson,
  });

  final LessonScript script;
  final Future<void> Function()? onComplete;

  /// 起始屏号（答错回链用）；越界按首屏或要点屏处理。
  final int initialScreen;

  /// 页头标题（课名，如「Unit 1 · Lesson 1」）。
  final String title;

  /// 本单元课表（右栏）；空则不显示这一块。
  final List<LearnSideLesson> unitLessons;

  /// 当前课在 [unitLessons] 里的下标（高亮用）。
  final int? currentLesson;

  @override
  State<LearnFlowPage> createState() => _LearnFlowPageState();
}

class _LearnFlowPageState extends State<LearnFlowPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  final ScrollController _scroll = ScrollController();
  late int _index = widget.initialScreen.clamp(0, widget.script.screens.length);
  int _wrong = 0;
  bool _checkPassed = false;

  List<LearnScreen> get _screens => widget.script.screens;
  bool get _onPoints => _index >= _screens.length;

  @override
  void dispose() {
    _speech.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _go(int to) => setState(() {
    _index = to.clamp(0, _screens.length);
    _wrong = 0;
    _checkPassed = false;
  });

  Future<void> _finish() async {
    await widget.onComplete?.call();
    if (mounted) Navigator.of(context).pop(true);
  }

  void _answer(LearnCheck c, int i) {
    if (i == c.answer) {
      setState(() => _checkPassed = true);
      return;
    }
    _wrong++;
    if (_wrong >= 2) {
      // 两次答错也放行，不卡人（设计 §1④）。
      setState(() => _checkPassed = true);
      return;
    }
    // 答错重放对应屏，不计分。
    final back = c.replayScreen.clamp(0, _screens.length - 1);
    setState(() {
      _index = back;
      _checkPassed = false;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('再看一遍这一屏，然后回来试试。')));
  }

  bool get _canNext {
    final s = _screens[_index];
    return s.type != LearnScreenType.check || _checkPassed;
  }

  static String _typeLabel(LearnScreenType t) => switch (t) {
    LearnScreenType.scene => '情境',
    LearnScreenType.vocab => '学单词',
    LearnScreenType.pattern => '学句型',
    LearnScreenType.check => '小检查',
  };

  @override
  Widget build(BuildContext context) {
    final total = _screens.length + 1;
    // EN-T-326：用共通 LessonScaffold，顶部带「学」环节与进度游标（第几屏/共几屏，只在页头一处）。
    return LessonScaffold(
      subject: 'english',
      title: widget.title == '学习'
          ? _lessonTitle(widget.script.lessonId)
          : widget.title,
      phase: 0,
      step: _index + 1,
      total: total,
      stepUnit: '屏',
      // 英语没有「闯」：与结算页一致，环节条不画闯。
      hiddenPhases: const {2},
      onClose: () => Navigator.of(context).maybePop(),
      report: englishReportButton(gameId: 'learn_flow'),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 960;
          // 舞台卡真正可用的高 = 内容区高 − 右上「跳过」− 底栏（约 100）；放不下才允许滚动，
          // 按钮仍固定在底部。手机窄屏（<600）情景句折行多（最长约 180 字要 17 行），
          // 卡高固定会把下半内容挤成 0 并溢出，所以窄屏一律让卡内容自己撑高、整体可滚。
          final compact =
              box.maxHeight - 100 < 470 || (!wide && box.maxWidth < 600);
          final main = _stage(context, compact: compact, wide: wide);
          return Column(
            children: [
              if (!_onPoints) _skip(),
              Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 7, child: main),
                          const SizedBox(width: 20),
                          Expanded(flex: 3, child: _side()),
                        ],
                      )
                    : main,
              ),
              const SizedBox(height: 8),
              _bottomBar(wide: wide),
            ],
          );
        },
      ),
    );
  }

  /// 底栏固定：左「上一屏」、右「下一屏」（模板规则，五科一致）；「跳过」是右上角小字。
  Widget _bottomBar({required bool wide}) {
    final prev = LxButton.secondary(
      key: const Key('learn-prev'),
      label: '上一屏',
      expand: false,
      onPressed: _index == 0 ? null : () => _go(_index - 1),
    );
    final next = _onPoints
        ? const SizedBox(width: 1)
        : LxButton.primary(
            key: const Key('learn-next'),
            label: '下一屏',
            expand: false,
            onPressed: _canNext ? () => _go(_index + 1) : null,
          );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [prev, next],
    );
  }

  /// 右上角小字「跳过」：不占底栏，不抢「下一屏」。
  Widget _skip() => Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      key: const Key('learn-skip'),
      onPressed: _onPoints ? null : () => _go(_screens.length),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: LxColors.textSecondary,
        textStyle: const TextStyle(
          fontFamily: LxTheme.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: const Text('跳过'),
    ),
  );

  Widget _frog({bool happy = false}) =>
      SceneAssets.character(happy ? 'en_frog_happy' : 'en_frog_explain') ??
      const Mascot(MascotPose.think);

  Widget _stage(
    BuildContext context, {
    required bool compact,
    required bool wide,
  }) {
    final onPoints = _onPoints;
    final s = onPoints ? null : _screens[_index];
    final bubble = onPoints
        ? '本课要点，记一记再去练习'
        : (s!.text.isNotEmpty ? s.text : (s.check?.prompt ?? ''));
    final card = StageCard(
      key: const Key('learn-stage'),
      bubble: bubble.isEmpty ? null : bubble,
      bubbleBeside: true,
      characterSize: compact ? 56 : (wide ? 112 : 80),
      colors: const [Color(0xFFE8ECFF), Color(0xFFD3DBFF)],
      scene: _frog(happy: onPoints),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: LayoutBuilder(
        builder: (context, c) => _content(context, c, compact: compact),
      ),
    );
    final goalNarrow =
        !wide && _index == 0 && !onPoints && widget.script.goal != null;
    final goalRow = goalNarrow
        ? Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              key: const Key('learn-goal'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 6),
                  child: Icon(Icons.flag_rounded, size: 20),
                ),
                Expanded(
                  child: Text(
                    widget.script.goal!,
                    style: const TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )
        : null;
    if (compact) {
      return Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [?goalRow, card],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?goalRow,
        Expanded(child: card),
      ],
    );
  }

  /// 舞台下半内容：图、词、拼读、检查题。有限高时图按剩余高度缩放，放不下才在卡内滚动。
  Widget _content(
    BuildContext context,
    BoxConstraints c, {
    required bool compact,
  }) {
    if (_onPoints) {
      return SingleChildScrollView(
        child: Column(
          key: const Key('learn-points'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in widget.script.keyPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LxCard(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontFamily: LxTheme.fontFamily,
                        fontSize: 17,
                        height: 1.4,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Center(
              child: LxButton.primary(
                key: const Key('learn-complete'),
                label: '学完了，去练习',
                expand: false,
                onPressed: _finish,
              ),
            ),
          ],
        ),
      );
    }
    final s = _screens[_index];
    final bounded = c.hasBoundedHeight;
    // 估算图以外内容占的高度，剩下的给图。
    var rest = 0.0;
    if (s.words.isNotEmpty) rest += 56 + 12 + 56 + 12;
    for (final w in s.words) {
      if (phonicsFor(w) != null) rest += 72;
    }
    if (s.check != null) rest += 40 + s.check!.options.length * 72 + 24;
    final picH = bounded
        ? (c.maxHeight - rest).clamp(72.0, 360.0)
        : (compact ? 112.0 : 160.0);
    final body = Column(
      key: Key('learn-screen-$_index'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.type != LearnScreenType.check) _pictures(s, picH),
        if (s.words.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final w in s.words)
                LxButton.secondary(
                  label: w,
                  expand: false,
                  onPressed: () => _speech.speak(w),
                ),
              LxButton.secondary(
                label: '慢速听',
                expand: false,
                onPressed: () async {
                  for (final w in s.words) {
                    await _speech.speakSlow(w);
                  }
                },
              ),
            ],
          ),
          // 拼读拆分（EN-T-255 ①）：字母组合与发音一一对应、分色显示。
          for (final w in s.words)
            if (phonicsFor(w) case final parts?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: PhonicsSplitView(
                  key: Key('learn-phonics-$w'),
                  parts: parts,
                ),
              ),
        ],
        if (s.check != null) ...[
          Text(s.check!.prompt, style: Theme.of(context).textTheme.titleMedium),
          for (var i = 0; i < s.check!.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ChoiceTile(
                key: Key('learn-option-$i'),
                subject: 'english',
                label: s.check!.options[i],
                onTap: _checkPassed ? null : () => _answer(s.check!, i),
              ),
            ),
          if (_checkPassed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('好了，点「下一屏」看本课要点。'),
            ),
        ],
      ],
    );
    if (!bounded) return body;
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight),
        child: Center(child: body),
      ),
    );
  }

  /// 右栏（宽屏）：本课目标、本课路线、本单元课表（高亮当前课）。
  Widget _side() {
    final color = LxColors.subjectColor('english');
    final goal = widget.script.goal ?? '';
    Widget card(Widget child) =>
        LxCard(large: true, padding: const EdgeInsets.all(20), child: child);
    TextStyle h = const TextStyle(
      fontFamily: LxTheme.fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: LxColors.text,
    );
    // 连续同类的屏合成一行（如「2–6 学句型」），当前屏所在行高亮。
    final groups = <(int, int, String)>[];
    for (var i = 0; i <= _screens.length; i++) {
      final label = i == _screens.length
          ? '本课要点'
          : _typeLabel(_screens[i].type);
      if (groups.isNotEmpty && groups.last.$3 == label && i < _screens.length) {
        groups[groups.length - 1] = (groups.last.$1, i, label);
      } else {
        groups.add((i, i, label));
      }
    }
    final route = <Widget>[
      for (final g in groups)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (_index >= g.$1 && _index <= g.$2)
                      ? color
                      : LxColors.subjectTint('english'),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  g.$1 == g.$2 ? '${g.$1 + 1}' : '${g.$1 + 1}–${g.$2 + 1}',
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: (_index >= g.$1 && _index <= g.$2)
                        ? Colors.white
                        : LxColors.subjectTextColor('english'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  g.$3,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 16,
                    fontWeight: (_index >= g.$1 && _index <= g.$2)
                        ? FontWeight.w800
                        : FontWeight.w400,
                    color: LxColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
    return SingleChildScrollView(
      key: const Key('learn-side'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (goal.isNotEmpty) ...[
            Container(
              key: const Key('learn-goal-side'),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LxColors.subjectGradient('english'),
                borderRadius: BorderRadius.circular(LxTheme.largeCardRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '本课学习目标',
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    goal,
                    style: const TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 18,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('这一课怎么学', style: h)),
                    Text(
                      '共 ${_screens.length + 1} 屏',
                      style: const TextStyle(
                        fontFamily: LxTheme.fontFamily,
                        fontSize: 14,
                        color: LxColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ...route,
              ],
            ),
          ),
          if (widget.unitLessons.isNotEmpty) ...[
            const SizedBox(height: 12),
            card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('本单元 · ${widget.unitLessons.length} 课', style: h),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      for (var n = 0; n < widget.unitLessons.length; n++)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.unitLessons[n].done
                                  ? Icons.check_circle_rounded
                                  : (n == widget.currentLesson
                                        ? Icons.play_circle_fill_rounded
                                        : Icons.radio_button_unchecked_rounded),
                              size: 20,
                              color:
                                  widget.unitLessons[n].done ||
                                      n == widget.currentLesson
                                  ? color
                                  : LxColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.unitLessons[n].name,
                              style: TextStyle(
                                fontFamily: LxTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: n == widget.currentLesson
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: LxColors.text,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 每屏一排图（EN-T-702）：词图或本单元插图；有限高时按 [h] 等比缩放，不撑破同屏。
  Widget _pictures(LearnScreen s, double h) {
    // 需要精确、带文字的图（对话气泡、思维导图、家庭树等）用代码画。
    final figure = learnFigureFor(widget.script.lessonId, _index + 1);
    if (figure != null) {
      return Padding(
        key: const Key('learn-pictures'),
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: figure,
      );
    }
    final assets = learnPictureAssets(s, widget.script.lessonId);
    // 没有词图、只剩单元抽象小图的屏（第 1 屏场景屏、小活动屏）：改用本课课图。
    final onlyUnitArt = assets.length == 1 && assets.first.contains('/units/');
    if (onlyUnitArt && lessonSceneAsset(widget.script.lessonId) != null) {
      return Padding(
        key: const Key('learn-pictures'),
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        // 课图 960×400 整张显示、不裁：高度不超过剩余高 [h]，宽屏也不超过屏高的 34%
        //（图下面的情景句和「下一屏」一眼可见）。
        child: LessonSceneImage(
          key: const Key('learn-scene-image'),
          lessonId: widget.script.lessonId,
          learn: _index == 0,
          maxHeight: math.min(h, MediaQuery.sizeOf(context).height * 0.34),
        ),
      );
    }
    return SizedBox(
      key: const Key('learn-pictures'),
      height: h,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < assets.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Flexible(
              child: SvgPicture.asset(
                assets[i],
                bundle: englishBundle,
                height: h,
                fit: BoxFit.contain,
                placeholderBuilder: (_) => SizedBox(height: h),
                errorBuilder: (_, _, _) => SizedBox(height: h),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 页头课名：`u1-a` → `Unit 1 · Lesson 1`；认不出就写「学习」。
String _lessonTitle(String lessonId) {
  final m = RegExp(r'^u(\d+)-([a-z])$').firstMatch(lessonId);
  if (m == null) return '学习';
  return 'U${m.group(1)} · Lesson ${m.group(2)!.codeUnitAt(0) - 0x60}';
}
