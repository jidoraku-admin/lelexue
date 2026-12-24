import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-263：PEP 三上 Unit 2 单元与题库数据校验（决定 0082，R-13）。
void main() {
  final unit = jsonDecode(
    File('assets/data/pep/unit2.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final bank = jsonDecode(
    File('assets/data/pep/question_bank/unit2_choose.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final learn = jsonDecode(
    File('assets/learn/pep/unit2.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final kpIds = (unit['knowledgePoints'] as List)
      .map((e) => (e as Map)['id'] as String)
      .toSet();
  final words = (unit['words'] as List).cast<Map<String, dynamic>>();
  final questions = (bank['questions'] as List).cast<Map<String, dynamic>>();
  final art = Directory('assets/art/pep/words')
      .listSync()
      .map((e) => e.uri.pathSegments.last.replaceAll('.svg', ''))
      .toSet();

  test('文件头：版本、册、单元与来源', () {
    expect(unit['edition'], 'pep');
    expect(unit['volume'], 'g3a');
    expect(unit['unit'], 'Unit 2');
    expect(unit['title'], 'Different families');
    expect((unit['source'] as String).trim(), isNotEmpty);
    expect(['ai', 'human'], contains(unit['authored_by']));
    expect(unit['source'], isNot(contains('source-texts')));
  });

  test('词表：页码在 16–21，词图齐全的家人词都有图', () {
    expect(words.length, greaterThanOrEqualTo(15));
    for (final w in words) {
      expect((w['en'] as String).trim(), isNotEmpty);
      expect((w['zh'] as String).trim(), isNotEmpty);
      expect(w['page'], inInclusiveRange(16, 21));
    }
    final lessonWords = (unit['lessons'] as List).expand(
      (l) => ((l as Map)['words'] as List).cast<String>(),
    );
    final all = words.map((w) => w['en']).toSet();
    for (final w in lessonWords) {
      expect(all, contains(w), reason: '课词不在词表：$w');
      // 口语别名与代词共用或不配图：grandma/grandpa 用 grandmother/grandfather 的图。
      final key =
          const {'grandma': 'grandmother', 'grandpa': 'grandfather'}[w] ?? w;
      if (w == 'me') continue;
      expect(art, contains(key), reason: '缺词图：$w');
    }
  });

  test('三课按课组织，知识点都存在，每个知识点至少挂一课', () {
    final lessons = (unit['lessons'] as List).cast<Map<String, dynamic>>();
    final learnIds = (learn['lessons'] as List)
        .map((l) => (l as Map)['lessonId'])
        .toList();
    expect(
      lessons.map((l) => l['lessonId']).toList(),
      learnIds.take(lessons.length).toList(),
    );
    final used = <String>{};
    for (final l in lessons) {
      for (final k in (l['knowledgePoints'] as List).cast<String>()) {
        expect(kpIds, contains(k));
        used.add(k);
      }
    }
    expect(used, kpIds);
  });

  test('题库：每课至少 3 题，id 唯一，答案下标有效，选项互不相同', () {
    final ids = <String>{};
    final perLesson = <int, int>{};
    for (final q in questions) {
      expect(ids.add(q['id'] as String), isTrue);
      expect(q['itemType'], 'choose');
      for (final k in (q['knowledgePoints'] as List).cast<String>()) {
        expect(kpIds, contains(k));
      }
      final opts = (q['options'] as List)
          .map((o) => (o as Map)['text'] as String)
          .toList();
      expect(opts.toSet().length, opts.length);
      expect(opts.length, inInclusiveRange(2, 4));
      final idx = (q['answer'] as Map)['index'] as int;
      expect(idx, inInclusiveRange(0, opts.length - 1));
      expect(((q['explanation'] as Map)['text'] as String).trim(), isNotEmpty);
      expect((q['source'] as Map)['origin'], 'original');
      perLesson.update(q['lesson'] as int, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(perLesson.keys.toSet(), {1, 2, 3});
    for (final n in perLesson.values) {
      expect(n, greaterThanOrEqualTo(3));
    }
  });

  test('课本原文不入产品：题干不含整句课文，文件不引用 source-texts', () {
    final raw = File('assets/data/pep/question_bank/unit2_choose.json')
        .readAsStringSync();
    expect(raw, isNot(contains('source-texts')));
    expect(raw, isNot(contains('Hi, Sarah')));
    expect(raw, isNot(contains('Hello, hello, hello')));
  });
}
