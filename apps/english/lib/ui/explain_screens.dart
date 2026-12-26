import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import 'word_icon.dart';

/// 英语「学」页讲明白分屏（EN-T-451）：是什么、为什么、演示每屏都有配图和朗读喇叭，
/// 不再是纯文字。配图用本屏文字里出现的英文词的专门图标（沿用 EN-T-410 映射，不用首字圆标），
/// 没有可配的词时用本屏的主题图标。喇叭播本屏（缺则本课）里有私有库配音的英文词句。
class ExplainScreenVisual {
  const ExplainScreenVisual(this.icons, this.words);
  final List<IconData> icons;
  final List<String> words;
}

final RegExp _enChunk = RegExp(r"[A-Za-z][A-Za-z' ,.!?]*[A-Za-z!?.]|[A-Za-z]");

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
  for (final chunk in explainEnglishChunks(text)) {
    final cands = [chunk, ...chunk.split(RegExp(r'\s+'))];
    for (final w in cands) {
      final i = wordIcon(w);
      if (i != null && !icons.contains(i)) {
        icons.add(i);
        words.add(w.replaceAll(RegExp(r'[!?.,]'), ''));
        break;
      }
    }
    if (icons.length >= 4) break;
  }
  if (icons.isEmpty) return ExplainScreenVisual([fallback], const []);
  return ExplainScreenVisual(icons, words);
}

const _sectionIcon = {
  '是什么': Icons.lightbulb_outline,
  '为什么': Icons.help_outline,
  '演示': Icons.touch_app,
};

/// 「演示」屏的操作提示：把对演示的描述改成一句让孩子动手的话。
String explainDemoHint(String demoText) => '动手试一试：${demoText.trim()}';

typedef ExplainSpeak = Future<void> Function(String text);

class EnglishExplainScreens extends StatelessWidget {
  const EnglishExplainScreens({
    super.key,
    required this.lesson,
    this.speak,
    this.audioKeys,
  });

  final ExplainLesson lesson;

  /// 朗读回调；默认用 [SpeechPlayer]。
  final ExplainSpeak? speak;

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
            visual: explainScreenVisual(
              s.value,
              _sectionIcon[s.key] ?? Icons.menu_book,
            ),
            speakTexts: _speakTexts(explainEnglishChunks(s.value), all),
            speak: speak,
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
  });
  final String title;
  final String text;
  final ExplainScreenVisual visual;
  final List<String> speakTexts;
  final ExplainSpeak? speak;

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
      await _player!.speak(t);
    }
  }

  Future<void> _play() async {
    final f = widget.speak;
    for (final t in widget.speakTexts) {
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
