import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/widgets/widgets.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared/narration/narration_speaker.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/word_art_index.dart';
import 'learn_figures.dart';
import 'word_icon.dart';

/// 英语「学」页讲明白分屏（EN-T-451）：是什么、为什么、演示每屏都有配图和朗读喇叭，
/// 不再是纯文字。配图用本屏文字里出现的英文词的专门图标（沿用 EN-T-410 映射，不用首字圆标），
/// 没有可配的词时用本屏的主题图标。喇叭播本屏（缺则本课）里有私有库配音的英文词句。
class ExplainScreenVisual {
  const ExplainScreenVisual(this.icons, this.words, [this.arts = const []]);
  final List<IconData> icons;
  final List<String> words;

  /// 与 [icons] 同序：该词没有专门图标但有自制插画时的资源路径，否则为 null。
  final List<String?> arts;
}

final RegExp _enChunk = RegExp(r"[A-Za-z][A-Za-z' ,.!?]*[A-Za-z!?.]|[A-Za-z]");

/// 讲解页里意思固定的词用专门画：cut=切蛋糕，seven（讲几点钟时）=七点的钟面。
String? _explainArtOverride(String w, String text) {
  final k = w.toLowerCase().replaceAll(RegExp(r"[!?.,]"), '');
  if (k == 'cut') return 'assets/art/pep/explain/cut-cake.svg';
  if (k == 'seven' && text.toLowerCase().contains("o'clock")) {
    return 'assets/art/pep/explain/seven-oclock.svg';
  }
  return null;
}

/// 从一段中文讲解文字里取出英文词句（去重、保序）。
List<String> explainEnglishChunks(String text) {
  final out = <String>[];
  for (final m in _enChunk.allMatches(text)) {
    final s = m.group(0)!.trim();
    if (s.isNotEmpty && !out.contains(s)) out.add(s);
  }
  return out;
}

/// 本屏配图：英文词句里有专门图标的词，最多 4 个；没有则返回主题图标。
ExplainScreenVisual explainScreenVisual(String text, IconData fallback) {
  final icons = <IconData>[];
  final words = <String>[];
  final arts = <String?>[];
  for (final chunk in explainEnglishChunks(text)) {
    final parts = chunk.split(RegExp(r'\s+'));
    // 复数词（apples、flowers）退回单数找图标。
    final cands = [
      chunk,
      ...parts,
      ...parts
          .where((w) => w.length > 3 && w.toLowerCase().endsWith('s'))
          .map((w) => w.substring(0, w.length - 1)),
    ];
    for (final w in cands) {
      if (isNoPictureWord(w)) continue;
      // 讲解里的 cut 是切蛋糕、seven 是几点钟：用对应的画，不用剪刀和七个橘子。
      final over = _explainArtOverride(w, text);
      if (over != null) {
        if (!arts.contains(over)) {
          icons.add(Icons.image_outlined);
          arts.add(over);
          words.add(w.replaceAll(RegExp(r'[!?.,]'), ''));
        }
        break;
      }
      final i = wordIcon(w);
      if (i != null && !icons.contains(i)) {
        icons.add(i);
        arts.add(null);
        words.add(w.replaceAll(RegExp(r'[!?.,]'), ''));
        break;
      }
      // 没有专门图标但有自制插画的词（如 elephant）用插画。
      final a = i == null ? wordArtAssetFor(w) : null;
      if (a != null && !arts.contains(a)) {
        icons.add(Icons.image_outlined);
        arts.add(a);
        words.add(w.replaceAll(RegExp(r'[!?.,]'), ''));
        break;
      }
    }
    if (icons.length >= 4) break;
  }
  if (icons.isEmpty) return ExplainScreenVisual([fallback], const []);
  return ExplainScreenVisual(icons, words, arts);
}

/// 本屏文字里没有可配图的词时，改用本课其他屏出现的英文词配图（仍是专门图标，不是主题图标）。
ExplainScreenVisual explainLessonVisual(
  ExplainLesson lesson,
  String text,
  IconData fallback,
) {
  final own = explainScreenVisual(text, fallback);
  if (own.words.isNotEmpty) return own;
  final all = [
    ...lesson.script.sections.map((s) => s.value),
    ..._demoStrings(lesson.demo?.data),
  ].join(' ');
  final shared = explainScreenVisual(all, fallback);
  return shared.words.isNotEmpty ? shared : own;
}

Iterable<String> _demoStrings(Object? v) sync* {
  if (v is String) {
    yield v;
  } else if (v is Map) {
    for (final e in v.values) {
      yield* _demoStrings(e);
    }
  } else if (v is Iterable) {
    for (final e in v) {
      yield* _demoStrings(e);
    }
  }
}

const _sectionIcon = {
  '是什么': Icons.lightbulb_outline,
  '为什么': Icons.help_outline,
  '演示': Icons.touch_app,
};

/// 「演示」屏的操作提示：把对演示的描述改成一句让孩子动手的话。
String explainDemoHint(String demoText) => '动手试一试：${demoText.trim()}';

typedef ExplainSpeak = Future<void> Function(String text);

/// 设备朗读兜底（不上传、不依赖私有库）：本屏没有配音的英文词句时，用设备中文朗读本屏文字。
/// 由共通 NarrationSpeaker 朗读：没有语音或 4 秒没出声会提示，不再静默。
final NarrationSpeaker _deviceZh = NarrationSpeaker();

Future<void> deviceSpeakZh(String text) async {
  if (!SpeechPlayer.enabled) return;
  _deviceZh.speak(text);
}

class EnglishExplainScreens extends StatelessWidget {
  const EnglishExplainScreens({
    super.key,
    required this.lesson,
    this.speak,
    this.audioKeys,
    this.deviceSpeak,
  });

  final ExplainLesson lesson;

  /// 朗读回调；默认用 [SpeechPlayer]。
  final ExplainSpeak? speak;

  /// 设备朗读兜底回调；默认 [deviceSpeakZh]。
  final ExplainSpeak? deviceSpeak;

  /// 有配音的文本集合；为 null 时不过滤（测试用）。
  final Set<String>? audioKeys;

  @override
  Widget build(BuildContext context) {
    final all = lesson.script.sections
        .expand((s) => explainEnglishChunks(s.value))
        .toList();
    return Column(
      key: const Key('explainTextFallback'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in lesson.script.sections)
          _ScreenCard(
            title: s.key,
            text: s.key == '演示' ? explainDemoHint(s.value) : s.value,
            visual: explainLessonVisual(
              lesson,
              s.value,
              _sectionIcon[s.key] ?? Icons.menu_book,
            ),
            extra: s.key == '演示' ? explainDemoExtra(lesson.lessonId) : null,
            speakTexts: _speakTexts(explainEnglishChunks(s.value), all),
            speak: speak,
            deviceSpeak: deviceSpeak,
          ),
      ],
    );
  }

  List<String> _speakTexts(List<String> own, List<String> all) {
    final src = own.isNotEmpty ? own : all;
    return audioKeys == null
        ? src
        : src.where(audioKeys!.contains).toList(growable: false);
  }
}

class _ScreenCard extends StatefulWidget {
  const _ScreenCard({
    required this.title,
    required this.text,
    required this.visual,
    required this.speakTexts,
    required this.speak,
    required this.deviceSpeak,
    this.extra,
  });

  /// 演示屏的动手演示（变色物体、七点大钟）。
  final Widget? extra;
  final String title;
  final String text;
  final ExplainScreenVisual visual;
  final List<String> speakTexts;
  final ExplainSpeak? speak;
  final ExplainSpeak? deviceSpeak;

  @override
  State<_ScreenCard> createState() => _ScreenCardState();
}

class _ScreenCardState extends State<_ScreenCard> {
  SpeechPlayer? _player;

  Future<void> _playOne(String t) async {
    final f = widget.speak;
    if (f != null) {
      await f(t);
    } else {
      _player ??= SpeechPlayer();
      // 没有录音的词（图标上的半截词）点了不出声也不弹错误提示
      if (!await _player!.hasAudio(t)) return;
      await _player!.speak(t);
    }
  }

  Future<void> _play() async {
    final f = widget.speak;
    if (widget.speakTexts.isEmpty) {
      await (widget.deviceSpeak ?? deviceSpeakZh)(widget.text);
      return;
    }
    var texts = widget.speakTexts;
    if (f == null) {
      // 真播放：没有录音的片段（How old、years old 这类半句）跳过；一句都没有就用设备朗读中文
      _player ??= SpeechPlayer();
      final ok = <String>[];
      for (final t in texts) {
        if (await _player!.hasAudio(t)) ok.add(t);
      }
      texts = ok;
      if (texts.isEmpty) {
        await (widget.deviceSpeak ?? deviceSpeakZh)(widget.text);
        return;
      }
    }
    for (final t in texts) {
      if (f != null) {
        await f(t);
      } else {
        _player ??= SpeechPlayer();
        await _player!.speak(t);
      }
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visual;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontFamily: LxTheme.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: LxColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    key: Key('explainSpeaker-${widget.title}'),
                    tooltip: '朗读',
                    icon: const Icon(Icons.volume_up),
                    onPressed: _play,
                  ),
                ],
              ),
              Wrap(
                key: Key('explainVisual-${widget.title}'),
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < v.icons.length; i++)
                    InkWell(
                      key: Key('explainTap-${widget.title}-$i'),
                      onTap: i < v.words.length
                          ? () => _playOne(v.words[i])
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          children: [
                            if (i < v.arts.length && v.arts[i] != null)
                              SvgPicture.asset(
                                v.arts[i]!,
                                bundle: englishBundle,
                                width: 40,
                                height: 40,
                                errorBuilder: (_, _, _) =>
                                    Icon(v.icons[i], size: 40),
                              )
                            else
                              Icon(v.icons[i], size: 40, color: LxColors.text),
                            if (i < v.words.length)
                              Text(
                                v.words[i],
                                style: TextStyle(
                                  fontFamily: LxTheme.fontFamily,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (widget.extra != null) ...[
                const SizedBox(height: 8),
                widget.extra!,
              ],
              const SizedBox(height: 8),
              Text(
                widget.text,
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: UiTokens.bodyFont,
                  color: LxColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 演示屏的动手演示：u5-a、u5-c 点一点物体变色并出问句答句；u6-c 摆一个 7:00 的大钟。
Widget? explainDemoExtra(String lessonId) {
  switch (lessonId) {
    case 'u5-a':
      return const _ColorChangeDemo(
        key: Key('explain-color-demo'),
        colors: ['red', 'yellow', 'green', 'blue', 'pink'],
      );
    case 'u5-c':
      return const _ColorChangeDemo(
        key: Key('explain-color-demo'),
        colors: ['blue', 'black', 'white', 'orange', 'pink'],
      );
    case 'u6-c':
      return const ClockFigure(key: Key('explain-clock-7'), hour: 7);
  }
  return null;
}

const _demoColor = {
  'red': Color(0xFFE53935),
  'yellow': Color(0xFFFDD835),
  'green': Color(0xFF43A047),
  'blue': Color(0xFF1E88E5),
  'pink': Color(0xFFF48FB1),
  'black': Color(0xFF212121),
  'white': Color(0xFFFFFFFF),
  'orange': Color(0xFFFB8C00),
};

/// 点一下，气球换一种颜色，同时写出 What colour is it? It's ___.（不用定时器，点才变）。
class _ColorChangeDemo extends StatefulWidget {
  const _ColorChangeDemo({super.key, required this.colors});
  final List<String> colors;

  @override
  State<_ColorChangeDemo> createState() => _ColorChangeDemoState();
}

class _ColorChangeDemoState extends State<_ColorChangeDemo> {
  var _i = 0;

  @override
  Widget build(BuildContext context) {
    final name = widget.colors[_i];
    return Center(
      child: InkWell(
        key: const Key('explain-color-tap'),
        onTap: () => setState(() => _i = (_i + 1) % widget.colors.length),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _demoColor[name],
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF2B2118), width: 3),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "What colour is it? It's $name.",
              style: TextStyle(
                fontFamily: LxTheme.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: LxColors.text,
              ),
            ),
            Text(
              '点一点，换个颜色',
              style: TextStyle(
                fontFamily: LxTheme.fontFamily,
                fontSize: 12,
                color: LxColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
