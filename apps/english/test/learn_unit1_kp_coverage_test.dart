import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-475：第 1 单元「学」页与课页一一对应（3 课），且单元每个知识点的句型都在 u1-a/b/c 的学页里教到
/// （原来多出的 u1-d、u1-e 已并入前三课，不能因此漏掉知识点）。
Map<String, dynamic> _read(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final unit = _read('assets/data/pep/unit1.json');
  final learn = _read('assets/learn/pep/unit1.json');
  final lessonIds = (unit['lessons'] as List)
      .map((l) => (l as Map)['lessonId'])
      .toList();
  final learnLessons = (learn['lessons'] as List).cast<Map<String, dynamic>>();

  test('学页课数与课页课数一致，课号一一对应', () {
    expect(learnLessons.map((l) => l['lessonId']).toList(), lessonIds);
    expect(lessonIds.length, 3);
  });

  test('第 1 单元每个知识点的每个句型都在三课学页里教到', () {
    String clean(String t) => t
        .replaceAll('___', '')
        .replaceAll(RegExp(r'[.!?]+$'), '')
        .trim();
    final all = jsonEncode(learnLessons);
    for (final k in (unit['knowledgePoints'] as List).cast<Map<String, dynamic>>()) {
      for (final t in (k['pattern'] as String).split(' / ')) {
        final term = clean(t);
        // 「I smile」这类 I+动词，只要动词在学页里出现即可。
        final needle = term.startsWith('I ') && term.split(' ').length == 2
            ? term.substring(2)
            : term;
        expect(
          RegExp(RegExp.escape(needle), caseSensitive: false).hasMatch(all),
          isTrue,
          reason: '${k['id']} 的「$t」没有在 u1-a/b/c 学页里教到',
        );
      }
    }
  });

  test('第 2～6 单元：学页与课页一一对应（3 课），每个知识点的每个句型都在三课学页里教到（EN-T-487）', () {
    for (var u = 2; u <= 6; u++) {
      final un = _read('assets/data/pep/unit$u.json');
      final ln = _read('assets/learn/pep/unit$u.json');
      final ids = (un['lessons'] as List).map((l) => (l as Map)['lessonId']).toList();
      final learnLessons = (ln['lessons'] as List).cast<Map<String, dynamic>>();
      expect(learnLessons.map((l) => l['lessonId']).toList(), ids,
          reason: 'Unit $u 学页课数应与课页一致');
      expect(ids.length, 3, reason: 'Unit $u');
      final all = jsonEncode(learnLessons);
      for (final k in (un['knowledgePoints'] as List).cast<Map<String, dynamic>>()) {
        final pattern = k['pattern'] as String?;
        if (pattern == null) continue;
        for (final t in pattern.split(' / ')) {
          // 范围「one–ten」要求两端都教到；含 ___ 的句型按片段逐段核对
          final frags = t
              .split(RegExp(r'___|–|(?<=[.?!]) '))
              .map((f) => f.replaceAll(RegExp(r'[.!?,\s]+$'), '').trim())
              .where((f) => f.isNotEmpty);
          for (final f in frags) {
            final needle = f.startsWith('I ') && f.split(' ').length == 2
                ? f.substring(2)
                : f;
            expect(
              RegExp(RegExp.escape(needle), caseSensitive: false).hasMatch(all),
              isTrue,
              reason: 'Unit $u ${k['id']} 的「$t」（片段「$f」）没有在三课学页里教到',
            );
          }
        }
      }
    }
  });
}
