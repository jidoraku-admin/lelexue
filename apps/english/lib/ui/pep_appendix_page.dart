import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../data/speech_player.dart';
import '../domain/pep_appendix.dart';
import 'explain_page.dart';
import 'unit_film_button.dart';

/// EN-T-352：「复习与附录」——Revision 4 页、附录 1 六首歌曲、附录 2 六首歌谣、附录 5 六句表达法、附录 6 字母表，各带练习。
class PepAppendixPage extends StatefulWidget {
  const PepAppendixPage({super.key});

  @override
  State<PepAppendixPage> createState() => _PepAppendixPageState();
}

class _PepAppendixPageState extends State<PepAppendixPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late final Future<AppendixData> _future = _load();
  late final _film = loadReviewFilm();
  final Map<String, int> _picked = {};

  Future<AppendixData> _load() async {
    final base = englishEditionBase('assets/learn');
    return parseAppendix(await englishBundle.loadString('$base/appendix.json'));
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  Widget _quiz(String id, AppendixQ q) {
    final picked = _picked[id];
    return LxCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(q.stem, style: Theme.of(context).textTheme.titleMedium),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ChoiceTile(
                  key: Key('$id-option-$i'),
                  subject: 'english',
                  label: q.options[i],
                  onTap: picked == q.answer
                      ? null
                      : () => setState(() => _picked[id] = i),
                ),
              ),
            if (picked != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(picked == q.answer ? '答对了！${q.explain}' : '再试一次。'),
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

  Widget _section(String id, String title, List<Widget> children) {
    return ExpansionTile(
      key: Key('appendix-section-$id'),
      title: Text(title),
      childrenPadding: const EdgeInsets.all(8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  List<Widget> _revision(AppendixData d) => [
    for (var i = 0; i < d.revisions.length; i++)
      LxCard(
        key: Key('revision-r${i + 1}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '课本第 ${d.revisions[i].page} 页 · ${d.revisions[i].title}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(d.revisions[i].goal),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [for (final p in d.revisions[i].points) _word(p)],
              ),
              for (var j = 0; j < d.revisions[i].practice.length; j++)
                _quiz('rev$i-q$j', d.revisions[i].practice[j]),
            ],
          ),
        ),
      ),
  ];

  List<Widget> _songs(AppendixData d) => [
    for (var i = 0; i < d.songs.length; i++)
      LxCard(
        key: Key('song-${i + 1}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '课本第 ${d.songs[i].page} 页 · ${d.songs[i].title}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(d.songs[i].goal),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [for (final w in d.songs[i].points) _word(w)],
              ),
              for (var j = 0; j < d.songs[i].practice.length; j++)
                _quiz('song$i-q$j', d.songs[i].practice[j]),
            ],
          ),
        ),
      ),
  ];

  List<Widget> _chants(AppendixData d) => [
    for (var i = 0; i < d.chants.length; i++)
      LxCard(
        key: Key('chant-${i + 1}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d.chants[i].title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(d.chants[i].goal),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [for (final w in d.chants[i].words) _word(w)],
              ),
              for (var j = 0; j < d.chants[i].practice.length; j++)
                _quiz('chant$i-q$j', d.chants[i].practice[j]),
            ],
          ),
        ),
      ),
  ];

  List<Widget> _expressions(AppendixData d) => [
    for (var i = 0; i < d.expressions.length; i++)
      LxCard(
        key: Key('expression-${i + 1}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.expressions[i].pattern,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${d.expressions[i].meaning}（${d.expressions[i].usage}）',
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '听一听',
                    icon: const Icon(Icons.volume_up),
                    onPressed: () => _speech.speak(d.expressions[i].pattern),
                  ),
                ],
              ),
              for (var j = 0; j < d.expressions[i].practice.length; j++)
                _quiz('exp$i-q$j', d.expressions[i].practice[j]),
            ],
          ),
        ),
      ),
  ];

  List<Widget> _alphabet(AppendixData d) => [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in d.alphabet)
          Chip(
            key: Key('alphabet-${a.lower}'),
            label: Text('${a.upper} ${a.lower}  ${a.word}'),
          ),
      ],
    ),
    for (var j = 0; j < d.alphabetPractice.length; j++)
      _quiz('abc-q$j', d.alphabetPractice[j]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('复习与附录'),
        actions: [englishReportButton(gameId: 'pep_appendix')],
      ),
      body: FutureBuilder<AppendixData>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return const LxEmptyState(message: '这部分暂时打不开，请稍后再试');
          }
          final d = snap.data;
          if (d == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              UnitFilmButton(
                film: _film,
                label: '选看：复习单元讲解片',
                buttonKey: const Key('review-film-button'),
              ),
              _section(
                'revision',
                'Revision 复习（${d.revisions.length} 页）',
                _revision(d),
              ),
              _section('songs', '附录 1 歌曲（${d.songs.length} 首）', _songs(d)),
              _section('chants', '附录 2 语音歌谣（${d.chants.length} 首）', _chants(d)),
              _section(
                'expressions',
                '附录 5 常用表达法（${d.expressions.length} 句）',
                _expressions(d),
              ),
              _section(
                'alphabet',
                '附录 6 字母表（${d.alphabet.length} 个字母）',
                _alphabet(d),
              ),
            ],
          );
        },
      ),
    );
  }
}
