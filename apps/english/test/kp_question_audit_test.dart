import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/kp_question_audit.dart';

String bank(Map<String, int> perKp) {
  var n = 0;
  return jsonEncode({
    'questions': [
      for (final e in perKp.entries)
        for (var i = 0; i < e.value; i++)
          {
            'id': 'q${n++}',
            'knowledgePoints': [e.key],
          },
    ],
  });
}

void main() {
  const audit = KpQuestionAudit();

  test('达到 20 题的知识点通过，不足的列出差额，0 题也列出', () {
    final r = audit.run(
      [
        bank({'k1': 20, 'k2': 19}),
      ],
      ['k1', 'k2', 'k3'],
    );
    expect(r.counts, {'k1': 20, 'k2': 19, 'k3': 0});
    expect(r.shortfalls, {'k2': 1, 'k3': 20});
    expect(r.isComplete, isFalse);
  });

  test('多个题库文件合并计数，重复 id 只计一次', () {
    final a = bank({'k1': 12});
    final b = jsonEncode({
      'questions': [
        {
          'id': 'q0',
          'knowledgePoints': ['k1'],
        },
        for (var i = 0; i < 8; i++)
          {
            'id': 'x$i',
            'knowledgePoints': ['k1'],
          },
      ],
    });
    final r = audit.run([a, b], ['k1']);
    expect(r.counts['k1'], 20);
    expect(r.isComplete, isTrue);
  });

  test('Unit 1 题库：统计每知识点题量并输出缺口（上线前必过）', () {
    final sources = [
      for (final f in Directory('assets/data/question_bank').listSync())
        if (f is File && f.path.contains('unit1_')) f.readAsStringSync(),
    ];
    final tsv = File('../../docs/data/english-g3a-u1-entry/knowledge_point.tsv')
        .readAsLinesSync()
        .skip(1);
    final kps = [for (final l in tsv) l.split('\t').first];
    final r = audit.run(sources, kps);
    // ignore: avoid_print
    print('Unit 1 每知识点题量：${r.counts}\n$r');
    expect(r.counts.keys, kps);
    expect(r.isComplete, isTrue, reason: r.toString());
  });

  test('Unit 2 题库：每个知识点不少于 20 题（EN-T-017）', () {
    final sources = [
      for (final f in Directory('assets/data/question_bank').listSync())
        if (f is File && f.path.contains('unit2_')) f.readAsStringSync(),
    ];
    final tsv = File('../../docs/data/english-g3a-u2-entry/knowledge_point.tsv')
        .readAsLinesSync()
        .skip(1);
    final kps = [for (final l in tsv) l.split('\t').first];
    final r = audit.run(sources, kps);
    // ignore: avoid_print
    print('Unit 2 每知识点题量：${r.counts}\n$r');
    expect(r.counts.keys, kps);
    expect(r.isComplete, isTrue, reason: r.toString());
  });

  test('Unit 3 题库：每个知识点不少于 20 题（EN-T-017）', () {
    final sources = [
      for (final f in Directory('assets/data/question_bank').listSync())
        if (f is File && f.path.contains('unit3_')) f.readAsStringSync(),
    ];
    final unit = jsonDecode(
      File('assets/data/unit3.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final kps = [
      for (final k in unit['knowledgePoints'] as List)
        (k as Map<String, dynamic>)['id'] as String,
    ];
    final r = audit.run(sources, kps);
    // ignore: avoid_print
    print('Unit 3 每知识点题量：${r.counts}\n$r');
    expect(r.counts.keys, kps);
    expect(r.isComplete, isTrue, reason: r.toString());
  });

  test('Unit 4 题库：每个知识点不少于 20 题（EN-T-017）', () {
    final sources = [
      for (final f in Directory('assets/data/question_bank').listSync())
        if (f is File && f.path.contains('unit4_')) f.readAsStringSync(),
    ];
    final unit = jsonDecode(
      File('assets/data/unit4.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final kps = [
      for (final k in unit['knowledgePoints'] as List)
        (k as Map<String, dynamic>)['id'] as String,
    ];
    final r = audit.run(sources, kps);
    // ignore: avoid_print
    print('Unit 4 每知识点题量：${r.counts}\n$r');
    expect(r.counts.keys, kps);
    expect(r.isComplete, isTrue, reason: r.toString());
  });
}
