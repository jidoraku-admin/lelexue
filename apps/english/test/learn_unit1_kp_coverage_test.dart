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
    final all = jsonEncode(learnLessons);
    String clean(String t) => t
        .replaceAll('___', '')
        .replaceAll(RegExp(r'[.!?]+$'), '')
        .trim();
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

  test('其他单元学页前三课与课页一一对应；第 2～6 单元各多一课 u?-d（只记录，不改）', () {
    for (var u = 2; u <= 6; u++) {
      final un = _read('assets/data/pep/unit$u.json');
      final ln = _read('assets/learn/pep/unit$u.json');
      final lessonIds = (un['lessons'] as List)
          .map((l) => (l as Map)['lessonId'])
          .toList();
      final learnIds = (ln['lessons'] as List)
          .map((l) => (l as Map)['lessonId'])
          .toList();
      expect(learnIds.take(lessonIds.length).toList(), lessonIds,
          reason: 'Unit $u');
      expect(learnIds.skip(lessonIds.length).toList(), ['u$u-d'],
          reason: 'Unit $u 多出的学页课（待产品决定并入前三课）');
    }
  });
}
