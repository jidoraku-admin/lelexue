/// EN-T-341：字母页（Letters and sounds）与 Reading time 的解析，数据在 assets/learn/pep/。
library;

import 'dart:convert';

import 'option_shuffle.dart';

class LetterItem {
  const LetterItem(this.upper, this.lower, this.sound, this.words);
  final String upper, lower, sound;
  final List<String> words;
}

class FirstSoundQ {
  const FirstSoundQ(this.word, this.options, this.answer);
  final String word;
  final List<String> options;
  final int answer;
}

/// 字母页的一道练习：[kind] 是 sounds（看词选首字母，B 类）或 read（拼读，A 类）。
class PageQ {
  const PageQ(this.kind, this.prompt, this.options, this.answer, this.backup);
  final String kind, prompt;
  final List<String> options;
  final int answer;
  final bool backup;
}

class LettersPage {
  const LettersPage({
    this.pageId = '',
    this.kpSounds,
    this.kpRead,
    this.kpNames,
    this.practice = const [],
    required this.unit,
    required this.title,
    required this.goal,
    required this.letters,
    required this.questions,
    required this.readWords,
  });
  final String pageId;
  final String? kpSounds, kpRead, kpNames;
  final List<PageQ> practice;
  final String unit, title, goal;
  final List<LetterItem> letters;
  final List<FirstSoundQ> questions;
  final List<String> readWords;
}

class ReadingQ {
  const ReadingQ(this.q, this.options, this.answer);
  final String q;
  final List<String> options;
  final int answer;
}

class ReadingPassage {
  const ReadingPassage({
    this.passageId = '',
    this.kp,
    required this.unit,
    required this.title,
    required this.sentences,
    required this.keyWords,
    required this.questions,
  });
  final String passageId;
  final String? kp;
  final String unit, title;
  final List<String> sentences, keyWords;
  final List<ReadingQ> questions;
}

bool _sameUnit(Object? a, String b) =>
    (a as String).toLowerCase() == b.trim().toLowerCase();

/// 取某单元（如 "Unit 1"）的字母页；没有返回 null。
LettersPage? parseLettersPage(String source, String unitCode) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  for (final raw in (root['pages'] as List)) {
    final p = raw as Map<String, dynamic>;
    if (!_sameUnit(p['unit'], unitCode)) continue;
    final kp = p['kp'] as Map<String, dynamic>?;
    return LettersPage(
      pageId: p['pageId'] as String? ?? '',
      kpSounds: kp?['sounds'] as String?,
      kpRead: kp?['read'] as String?,
      kpNames: kp?['names'] as String?,
      practice: [
        for (final q in (p['practice'] as List? ?? const []))
          _pageQ(q as Map<String, dynamic>, p['pageId'] as String? ?? ''),
      ],
      unit: p['unit'] as String,
      title: p['title'] as String,
      goal: p['goal'] as String,
      letters: [
        for (final l in (p['letters'] as List))
          LetterItem(
            l['upper'] as String,
            l['lower'] as String,
            l['sound'] as String,
            (l['words'] as List).cast<String>(),
          ),
      ],
      questions: [
        for (final q in (p['listenFirstSound'] as List))
          _firstSoundQ(q as Map<String, dynamic>),
      ],
      readWords: (p['readWords'] as List).cast<String>(),
    );
  }
  return null;
}

ReadingPassage? parseReadingPassage(String source, String unitCode) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  for (final raw in (root['passages'] as List)) {
    final p = raw as Map<String, dynamic>;
    if (!_sameUnit(p['unit'], unitCode)) continue;
    return ReadingPassage(
      passageId: p['passageId'] as String? ?? '',
      kp: p['kp'] as String?,
      unit: p['unit'] as String,
      title: p['title'] as String,
      sentences: (p['sentences'] as List).cast<String>(),
      keyWords: (p['keyWords'] as List).cast<String>(),
      questions: [
        for (final q in (p['questions'] as List))
          _readingQ(q as Map<String, dynamic>, p['passageId'] as String? ?? ''),
      ],
    );
  }
  return null;
}

PageQ _pageQ(Map<String, dynamic> q, String pageId) {
  final sh = shuffleOptions(
    'lp|$pageId|${q['prompt']}',
    (q['options'] as List).cast<String>(),
    q['answer'] as int,
  );
  return PageQ(
    q['kind'] as String,
    q['prompt'] as String,
    sh.options,
    sh.answerIndex,
    q['backup'] == true,
  );
}

FirstSoundQ _firstSoundQ(Map<String, dynamic> q) {
  final sh = shuffleOptions(
    q['word'] as String,
    (q['options'] as List).cast<String>(),
    q['answer'] as int,
  );
  return FirstSoundQ(q['word'] as String, sh.options, sh.answerIndex);
}

ReadingQ _readingQ(Map<String, dynamic> q, String passageId) {
  // EN-T-366：种子含篇 id，12 题各位置占比 ≤50%。
  final sh = shuffleOptions(
    'rt|$passageId|${q['q']}',
    (q['options'] as List).cast<String>(),
    q['answer'] as int,
  );
  return ReadingQ(q['q'] as String, sh.options, sh.answerIndex);
}
