import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';

import 'package:flutter_svg/flutter_svg.dart';

import '../data/english_assets.dart';
import '../domain/learn_pictures.dart';
import '../domain/learn_script.dart';
import '../domain/phonics_split.dart';
import '../domain/word_art_index.dart';
import 'learn_figures.dart';
import 'lesson_scene_image.dart';
import 'phonics_split_view.dart';

/// 学习关分屏播放（EN-T-244，设计 §1）：一屏只做一件事，可上一屏、下一屏、跳过。
/// 最后一屏是「本课要点」，点「学完了，去练习」回调 [onComplete] 并返回 true。
class LearnFlowPage extends StatefulWidget {
  const LearnFlowPage({
    super.key,
    required this.script,
    this.onComplete,
    this.initialScreen = 0,
  });

  final LessonScript script;
  final Future<void> Function()? onComplete;

  /// 起始屏号（答错回链用）；越界按首屏或要点屏处理。
  final int initialScreen;

  @override
  State<LearnFlowPage> createState() => _LearnFlowPageState();
}

class _LearnFlowPageState extends State<LearnFlowPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late int _index = widget.initialScreen.clamp(0, widget.script.screens.length);
  int _wrong = 0;
  bool _checkPassed = false;

  List<LearnScreen> get _screens => widget.script.screens;
  bool get _onPoints => _index >= _screens.length;

  @override
  void dispose() {
    _speech.dispose();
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

  @override
  Widget build(BuildContext context) {
    final total = _screens.length + 1;
    // EN-T-326：用共通 LessonScaffold，顶部带「学」环节与进度游标（第几屏/共几屏）。
    return LessonScaffold(
      subject: 'english',
      title: _lessonTitle(widget.script.lessonId),
      stepUnit: '屏',
      phase: 0,
      step: _index + 1,
      total: total,
      onClose: () => Navigator.of(context).maybePop(),
      report: englishReportButton(gameId: 'learn_flow'),
      body: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: LxButton.secondary(
              key: const Key('learn-skip'),
              onPressed: _onPoints ? null : () => _go(_screens.length),
              label: '跳过本课学习',
              expand: false,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            // 内容较短时在可用高度内垂直居中，避免下半屏整块空白。
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(child: _body(context)),
                ),
              ),
            ),
          ),
          Row(
            children: [
              LxButton.secondary(
                key: const Key('learn-prev'),
                label: '上一屏',
                expand: false,
                onPressed: _index == 0 ? null : () => _go(_index - 1),
              ),
              const Spacer(),
              if (!_onPoints)
                LxButton.primary(
                  key: const Key('learn-next'),
                  label: '下一屏',
                  expand: false,
                  onPressed: _canNext ? () => _go(_index + 1) : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_onPoints) {
      return Column(
        key: const Key('learn-points'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('本课要点', style: t.titleLarge),
          const SizedBox(height: 8),
          for (final p in widget.script.keyPoints)
            LxCard(child: ListTile(title: Text(p))),
          const SizedBox(height: 16),
          LxButton.primary(
            key: const Key('learn-complete'),
            label: '学完了，去练习',
            onPressed: _finish,
          ),
        ],
      );
    }
    final s = _screens[_index];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (wide && s.type != LearnScreenType.check && _hasPicture(s)) {
      // 宽屏：左边大图、右边文字（EN-T-889，同物理学页的左图右文）。
      final h = MediaQuery.sizeOf(context).height * 0.6;
      return Row(
        key: Key('learn-screen-$_index'),
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Center(
              child: SizedBox(
                height: h,
                child: FittedBox(
                  key: const Key('learn-wide-picture'),
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _tileScreen(s) ? 440 : 520,
                    child: _tileScreen(s)
                        ? _wordTiles(s, wide: true)
                        : _pictures(s, wide: true),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 5,
            child: _textColumn(context, s, withPictures: false, wide: true),
          ),
        ],
      );
    }
    return _textColumn(context, s, withPictures: true, wide: wide);
  }

  /// 词图屏：这一屏的词里有带插画的词，每个词做成「图＋词按钮」一块，点图和点按钮都发音。
  bool _tileScreen(LearnScreen s) {
    if (s.type == LearnScreenType.check || s.words.isEmpty) return false;
    if (learnFigureFor(widget.script.lessonId, _index + 1) != null) {
      return false;
    }
    return s.words.any(
      (w) => !isNoPictureWord(w) && wordArtAssetFor(w) != null,
    );
  }

  Widget _wordTiles(LearnScreen s, {bool wide = false}) {
    final tileW = wide ? 148.0 : 112.0;
    final pic = wide ? 96.0 : 72.0;
    return Padding(
      key: const Key('learn-pictures'),
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Center(
        child: Wrap(
          key: const Key('learn-word-tiles'),
          spacing: wide ? 12 : 8,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final w in s.words)
              SizedBox(
                width: tileW,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isNoPictureWord(w) && wordArtAssetFor(w) != null)
                      InkWell(
                        key: Key('learn-tile-pic-$w'),
                        onTap: () => _speech.speak(w),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SvgPicture.asset(
                            wordArtAssetFor(w)!,
                            bundle: englishBundle,
                            width: pic,
                            height: pic,
                            placeholderBuilder: (_) =>
                                SizedBox(width: pic, height: pic),
                            errorBuilder: (_, _, _) =>
                                SizedBox(width: pic, height: pic),
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    InkWell(
                      key: Key('learn-tile-btn-$w'),
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _speech.speak(w),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFC9CFEA),
                            width: 2,
                          ),
                        ),
                        // 长词（grandfather）缩小一点也要完整显示，不截断。
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            w,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontFamily: LxTheme.fontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 这一屏有没有配图（词图、本课课图或代码画的图）。
  bool _hasPicture(LearnScreen s) {
    if (_tileScreen(s)) return true;
    if (learnFigureFor(widget.script.lessonId, _index + 1) != null) return true;
    final assets = learnPictureAssets(s, widget.script.lessonId);
    if (assets.length == 1 &&
        assets.first.contains('/units/') &&
        lessonSceneAsset(widget.script.lessonId) != null) {
      return true;
    }
    return assets.isNotEmpty;
  }

  Widget _textColumn(
    BuildContext context,
    LearnScreen s, {
    required bool withPictures,
    bool wide = false,
  }) {
    final t = Theme.of(context).textTheme;
    return Column(
      key: withPictures ? Key('learn-screen-$_index') : null,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 每课学习目标：只在第一屏显示；课数据没写就不显示。
        if (_index == 0 && widget.script.goal != null)
          LxCard(
            key: const Key('learn-goal'),
            child: ListTile(
              leading: const Icon(Icons.flag),
              title: Text(widget.script.goal!),
            ),
          ),
        if (withPictures && s.type != LearnScreenType.check)
          _tileScreen(s) ? _wordTiles(s, wide: wide) : _pictures(s),
        Text(
          s.text,
          style: wide
              ? t.titleMedium?.copyWith(fontSize: 23, height: 1.55)
              : t.titleMedium,
        ),
        if (s.words.isNotEmpty) ...[
          const SizedBox(height: 12),
          if (!_tileScreen(s))
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in s.words)
                  LxButton.secondary(
                    label: w,
                    expand: false,
                    onPressed: () => _speech.speak(w),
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
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: LxButton.secondary(
              label: '慢速听',
              expand: false,
              onPressed: () async {
                for (final w in s.words) {
                  await _speech.speakSlow(w);
                }
              },
            ),
          ),
        ],
        if (s.check != null) ...[
          const SizedBox(height: 12),
          Text(s.check!.prompt, style: t.titleMedium),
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
  }

  /// 每屏一排图（EN-T-702）：词图或本单元插图，没有只剩文字的屏。
  Widget _pictures(LearnScreen s, {bool wide = false}) {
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
        child: LessonSceneImage(
          key: const Key('learn-scene-image'),
          lessonId: widget.script.lessonId,
          learn: _index == 0,
          // 宽屏把图收矮一点，图下面的情景句和「下一屏」一眼可见。
          maxHeight: wide
              ? null
              : (MediaQuery.sizeOf(context).height * 0.34).clamp(140.0, 400.0),
        ),
      );
    }
    final size = assets.length == 1 ? 160.0 : 96.0;
    return Padding(
      key: const Key('learn-pictures'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final a in assets)
              SvgPicture.asset(
                a,
                bundle: englishBundle,
                width: size,
                height: size,
                placeholderBuilder: (_) => SizedBox(width: size, height: size),
                errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
              ),
          ],
        ),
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
