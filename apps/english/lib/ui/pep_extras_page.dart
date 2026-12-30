import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../data/speech_player.dart';
import '../domain/pep_extras.dart';

/// EN-T-341：单元的「字母与阅读」——Letters and sounds 一页 + Reading time 一篇，各带练习。
class PepExtrasPage extends StatefulWidget {
  const PepExtrasPage({super.key, required this.unitCode});
  final String unitCode;

  @override
  State<PepExtrasPage> createState() => _PepExtrasPageState();
}

class _PepExtrasPageState extends State<PepExtrasPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late final Future<(LettersPage?, ReadingPassage?)> _future = _load();
  final Map<String, int> _picked = {};

  Future<(LettersPage?, ReadingPassage?)> _load() async {
    final base = englishEditionBase('assets/learn');
    final l = await englishBundle.loadString('$base/letters.json');
    final r = await englishBundle.loadString('$base/reading_time.json');
    return (
      parseLettersPage(l, widget.unitCode),
      parseReadingPassage(r, widget.unitCode),
    );
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  /// [listenWord] 不为空时是「听音选字母」题：题目下方放「听单词」按钮，点了读出这个词，可反复听。
  Widget _quiz(
    String id,
    String prompt,
    List<String> options,
    int answer, {
    String? listenWord,
  }) {
    final picked = _picked[id];
    return LxCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(prompt, style: Theme.of(context).textTheme.titleMedium),
            if (listenWord != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LxButton.secondary(
                  key: Key('$id-listen'),
                  label: '🔊 听单词',
                  expand: false,
                  onPressed: () => _speech.speak(listenWord),
                ),
              ),
            for (var i = 0; i < options.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: ChoiceTile(
                    key: Key('$id-option-$i'),
                    subject: 'english',
                    label: options[i],
                    state: picked == null || picked != i
                        ? ChoiceState.normal
                        : (picked == answer
                              ? ChoiceState.correct
                              : ChoiceState.selected),
                    onTap: picked == answer
                        ? null
                        : () => setState(() => _picked[id] = i),
                  ),
                ),
              ),
            if (picked != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(picked == answer ? '答对了！' : '再试一次。'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _word(String w) => LxButton.secondary(
    label: w,
    expand: false,
    onPressed: () => _speech.speak(w),
  );

  List<Widget> _letters(LettersPage p) {
    final t = Theme.of(context).textTheme;
    return [
      Text(p.title, style: t.titleLarge),
      const SizedBox(height: 4),
      Text(p.goal),
      const SizedBox(height: 8),
      for (final l in p.letters)
        LxCard(
          child: ListTile(
            title: Text('${l.upper} ${l.lower}   ${l.sound}'),
            subtitle: Wrap(
              spacing: 8,
              children: [for (final w in l.words) _word(w)],
            ),
          ),
        ),
      if (p.readWords.isNotEmpty) ...[
        Text('拼读小词', style: t.titleMedium),
        Wrap(spacing: 8, children: [for (final w in p.readWords) _word(w)]),
      ],
      for (var i = 0; i < p.questions.length; i++)
        _quiz(
          'letter-q$i',
          '听一听，「${p.questions[i].word}」以哪个字母开头？',
          p.questions[i].options,
          p.questions[i].answer,
          listenWord: p.questions[i].word,
        ),
    ];
  }

  List<Widget> _reading(ReadingPassage p) {
    final t = Theme.of(context).textTheme;
    return [
      Text('Reading time：${p.title}', style: t.titleLarge),
      const SizedBox(height: 8),
      for (final s in p.sentences)
        ListTile(
          dense: true,
          // 喇叭放在句子前面：宽屏下不会离句子很远
          leading: const Icon(Icons.volume_up),
          title: Text(s),
          onTap: () => _speech.speak(s),
        ),
      Wrap(
        spacing: 8,
        children: [for (final k in p.keyWords) Chip(label: Text(k))],
      ),
      for (var i = 0; i < p.questions.length; i++)
        _quiz(
          'read-q$i',
          p.questions[i].q,
          p.questions[i].options,
          p.questions[i].answer,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.unitCode} 字母与阅读'),
        actions: [
          englishReportButton(gameId: 'pep_extras', unit: widget.unitCode),
        ],
      ),
      body: FutureBuilder<(LettersPage?, ReadingPassage?)>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return const LxEmptyState(message: '这部分暂时打不开，请稍后再试');
          }
          final d = snap.data;
          if (d == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final letters = d.$1, reading = d.$2;
          if (letters == null && reading == null) {
            return const LxEmptyState(message: '这个单元没有字母与阅读内容');
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (letters != null) ..._letters(letters),
              if (reading != null) ...[
                const SizedBox(height: 16),
                ..._reading(reading),
              ],
            ],
          );
        },
      ),
    );
  }
}
