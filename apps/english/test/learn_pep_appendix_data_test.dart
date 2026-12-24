import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-343：PEP 三上附录 2 语音歌谣与附录 5 常用表达法数据校验（决定 0085、0087）。
void main() {
  final d = jsonDecode(
    File('assets/learn/pep/appendix.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final chants = (d['appendix2'] as List).cast<Map<String, dynamic>>();
  final exps = (d['appendix5'] as List).cast<Map<String, dynamic>>();

  void checkPractice(Map<String, dynamic> item) {
    final ps = (item['practice'] as List).cast<Map<String, dynamic>>();
    expect(ps.length, greaterThanOrEqualTo(2));
    for (final p in ps) {
      final opts = (p['options'] as List).cast<String>();
      expect(opts.toSet().length, opts.length);
      expect(p['answer'] as int, inInclusiveRange(0, opts.length - 1));
      expect((p['explain'] as String).isNotEmpty, isTrue);
    }
  }

  test('文件头', () {
    expect(d['edition'], 'pep');
    expect(d['volume'], 'g3a');
    expect(['ai', 'human'], contains(d['authored_by']));
  });

  test('附录 1：六首歌曲，页码 78–79，每首 ≥2 题，覆盖 Unit 1–6', () {
    final songs = (d['appendix1'] as List).cast<Map<String, dynamic>>();
    expect(songs.length, 6);
    expect(songs.map((s) => s['unit']).toList(), [
      for (var i = 1; i <= 6; i++) 'Unit $i',
    ]);
    for (final s in songs) {
      expect(s['textbookPage'], inInclusiveRange(78, 79));
      expect((s['points'] as List), isNotEmpty);
      checkPractice(s);
    }
  });

  test('附录 2：六首歌谣合计覆盖 26 个字母，页码在 80–82', () {
    expect(chants.length, 6);
    final all = <String>[];
    for (final c in chants) {
      expect(c['textbookPage'], inInclusiveRange(80, 82));
      all.addAll((c['letters'] as List).cast<String>());
      checkPractice(c);
    }
    expect(all.join(), 'abcdefghijklmnopqrstuvwxyz');
  });

  test('附录 2：听首音题答案与字母一致', () {
    for (final c in chants) {
      final ps = (c['practice'] as List).cast<Map<String, dynamic>>();
      final letters = (c['letters'] as List).cast<String>();
      final stem0 = ps[0]['stem'] as String;
      final opts = (ps[0]['options'] as List).cast<String>();
      expect(stem0.contains(letters.first), isTrue);
      expect(opts[ps[0]['answer'] as int][0], letters.first);
      final opts1 = (ps[1]['options'] as List).cast<String>();
      expect(opts1[ps[1]['answer'] as int][0], letters.last);
    }
  });

  test('附录 6：字母表 26 个字母大小写齐全，页码 91，例词含本字母', () {
    final abc = (d['appendix6'] as List).cast<Map<String, dynamic>>();
    expect(abc.length, 26);
    expect(abc.map((e) => e['lower']).join(), 'abcdefghijklmnopqrstuvwxyz');
    for (final e in abc) {
      final lower = e['lower'] as String;
      expect(e['upper'], lower.toUpperCase());
      expect(e['textbookPage'], 91);
      expect((e['exampleWord'] as String).toLowerCase(), contains(lower));
    }
  });

  test('附录 5：表达法句型齐全，页码在 89–90，每条至少 2 题', () {
    final patterns = exps.map((e) => e['pattern']).toList();
    for (final k in [
      'My name is ___.',
      'Do you have a pet?',
      'Do you like ___?',
      'How old are you?',
      'How many ___?',
    ]) {
      expect(patterns, contains(k));
    }
    for (final e in exps) {
      expect(e['textbookPage'], inInclusiveRange(89, 90));
      checkPractice(e);
    }
  });

  test('Revision Being a good guest：p74–77 共 4 页，每页至少 2 题，含 Goodbye', () {
    final rev = (d['revision'] as List).cast<Map<String, dynamic>>();
    expect(rev.map((e) => e['textbookPage']).toList(), [74, 75, 76, 77]);
    for (final r in rev) {
      checkPractice(r);
    }
    final pts = rev.expand((r) => (r['points'] as List).cast<String>());
    for (final k in [
      'arm',
      'ear',
      'eye',
      'hand',
      'mouth',
      'Thank you.',
      'Goodbye!',
    ]) {
      expect(pts, contains(k));
    }
  });
}
