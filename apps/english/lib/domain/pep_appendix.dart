/// EN-T-352：复习与附录（Revision、附录 1/2/5/6）解析，数据在 assets/learn/pep/appendix.json。
library;

import 'dart:convert';

import 'option_shuffle.dart';

class AppendixQ {
  const AppendixQ(this.stem, this.options, this.answer, this.explain);
  final String stem, explain;
  final List<String> options;
  final int answer;
}

class RevisionPage {
  const RevisionPage(
    this.page,
    this.title,
    this.goal,
    this.points,
    this.practice,
  );
  final int page;
  final String title, goal;
  final List<String> points;
  final List<AppendixQ> practice;
}

class SongItem {
  const SongItem(this.page, this.title, this.goal, this.points, this.practice);
  final int page;
  final String title, goal;
  final List<String> points;
  final List<AppendixQ> practice;
}

class ChantItem {
  const ChantItem(
    this.page,
    this.title,
    this.goal,
    this.letters,
    this.words,
    this.practice,
  );
  final int page;
  final String title, goal;
  final List<String> letters, words;
  final List<AppendixQ> practice;
}

class ExpressionItem {
  const ExpressionItem(
    this.page,
    this.pattern,
    this.meaning,
    this.usage,
    this.practice,
  );
  final int page;
  final String pattern, meaning, usage;
  final List<AppendixQ> practice;
}

class AlphabetLetter {
  const AlphabetLetter(this.upper, this.lower, this.word);
  final String upper, lower, word;
}

class AppendixData {
  const AppendixData({
    required this.revisions,
    required this.songs,
    required this.chants,
    required this.expressions,
    required this.alphabet,
    required this.alphabetPractice,
  });
  final List<RevisionPage> revisions;
  final List<SongItem> songs;
  final List<ChantItem> chants;
  final List<ExpressionItem> expressions;
  final List<AlphabetLetter> alphabet;
  final List<AppendixQ> alphabetPractice;
}

List<AppendixQ> _qs(Object? raw) => [
  for (final q in (raw as List? ?? const []).cast<Map<String, dynamic>>())
    _appendixQ(q),
];

AppendixQ _appendixQ(Map<String, dynamic> q) {
  final sh = shuffleOptions(
    q['stem'] as String,
    (q['options'] as List).cast<String>(),
    q['answer'] as int,
    salt: 1,
  );
  return AppendixQ(
    q['stem'] as String,
    sh.options,
    sh.answerIndex,
    (q['explain'] as String?) ?? '',
  );
}

AppendixData parseAppendix(String source) {
  final d = jsonDecode(source) as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String k) =>
      (d[k] as List? ?? const []).cast<Map<String, dynamic>>();
  return AppendixData(
    revisions: [
      for (final r in list('revision'))
        RevisionPage(
          r['textbookPage'] as int,
          r['title'] as String,
          r['goal'] as String,
          (r['points'] as List).cast<String>(),
          _qs(r['practice']),
        ),
    ],
    songs: [
      for (final c in list('appendix1'))
        SongItem(
          c['textbookPage'] as int,
          c['title'] as String,
          c['goal'] as String,
          (c['points'] as List).cast<String>(),
          _qs(c['practice']),
        ),
    ],
    chants: [
      for (final c in list('appendix2'))
        ChantItem(
          c['textbookPage'] as int,
          c['title'] as String,
          c['goal'] as String,
          (c['letters'] as List).cast<String>(),
          (c['exampleWords'] as List).cast<String>(),
          _qs(c['practice']),
        ),
    ],
    expressions: [
      for (final e in list('appendix5'))
        ExpressionItem(
          e['textbookPage'] as int,
          e['pattern'] as String,
          e['meaning'] as String,
          e['usage'] as String,
          _qs(e['practice']),
        ),
    ],
    alphabet: [
      for (final a in list('appendix6'))
        AlphabetLetter(
          a['upper'] as String,
          a['lower'] as String,
          a['exampleWord'] as String,
        ),
    ],
    alphabetPractice: _qs(d['appendix6Practice']),
  );
}
