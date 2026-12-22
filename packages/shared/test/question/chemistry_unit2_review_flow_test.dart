import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-f：化学审核执行（review-chemistry.md）第二单元回归。
/// 只读 apps/chemistry/assets/rj/g9a/data 的第二单元旧格式选择题，在测试内转为契约 v1 items，
/// 跑单题校验与唯一性校验；不改化学目录。数据迁移本身仍由化学对话完成。
const registry = <String, String>{'chemistry.choice': 'choice'};

const dataDir = '../../apps/chemistry/assets/rj/g9a/data';

const files = <String>[
  'chemistry_unit2_questions.json',
  'chemistry_unit2_e1_questions.json',
  'chemistry_unit2_e3_questions.json',
];

Map<String, dynamic> readJson(String name) =>
    jsonDecode(File('$dataDir/$name').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> legacy(String file) => [
      for (final s in readJson(file)['sets'] as List)
        for (final q in s['questions'] as List) q as Map<String, dynamic>,
    ];

List<Map<String, dynamic>> items() {
  final out = <Map<String, dynamic>>[];
  var n = 0;
  for (final f in files) {
    for (final q in legacy(f)) {
      n++;
      final level = q['level'] as int;
      out.add(<String, dynamic>{
        'id': 'chemistry.g9.v1.u02.i${n.toString().padLeft(3, '0')}',
        'subject': 'chemistry',
        'stage': 'junior',
        'grade': 9,
        'volume': 1,
        'unit': 'u02',
        'knowledgePoints': [q['knowledgePointId']],
        'itemType': 'chemistry.choice',
        'level': level,
        'difficulty': level,
        'stem': <String, dynamic>{'text': q['prompt']},
        'options': [
          for (final o in q['options'] as List) <String, dynamic>{'text': o},
        ],
        'answer': <String, dynamic>{
          'kind': 'choice',
          'index': q['answerIndex'],
        },
        if (q['explanation'] != null)
          'explanation': <String, dynamic>{'text': q['explanation']},
        'source': <String, dynamic>{'origin': 'original'},
        'version': 1,
        'status': 'draft',
      });
    }
  }
  return out;
}

void main() {
  final all = items();

  test('第二单元旧格式选择题不少于 62 题（主文件 ≥50、E1 6、E3 6，化学对话可增删）', () {
    expect(legacy(files[0]).length, greaterThanOrEqualTo(50));
    expect(legacy(files[1]).length, 6);
    expect(legacy(files[2]).length, 6);
    expect(all.length, greaterThanOrEqualTo(62));
  });

  test('转为契约 v1 后全部通过单题校验', () {
    for (final q in all) {
      expect(
        validateQuestion(q, registry: registry),
        isEmpty,
        reason: q['id'] as String,
      );
    }
  });

  test('化学内 id 唯一，同知识点题干不重复（V12）', () {
    expect(validateUniqueness(all), isEmpty);
  });

  test('清单 #2：选项互不重复，答案下标在范围内', () {
    for (final q in all) {
      final opts = [for (final o in q['options'] as List) o['text']];
      expect(opts.toSet().length, opts.length, reason: q['id'] as String);
      final idx = (q['answer'] as Map)['index'] as int;
      expect(idx >= 0 && idx < opts.length, isTrue, reason: q['id'] as String);
    }
  });

  test('清单 #5：每题均预写解析（0016）', () {
    for (final q in all) {
      final e = (q['explanation'] as Map?)?['text'] as String?;
      expect(
        e != null && e.trim().isNotEmpty,
        isTrue,
        reason: q['id'] as String,
      );
    }
  });

  test('清单 #4：第二单元三个文件均带安全提示；主文件与 E1 含「导管」', () {
    for (final f in files) {
      final tip = readJson(f)['safetyTip'] as String?;
      expect(tip != null && tip.trim().isNotEmpty, isTrue, reason: f);
      if (!f.contains('_e3_')) {
        expect(tip!.contains('导管'), isTrue, reason: f);
      }
    }
  });

  test('清单 #6：level 与 difficulty 一致，且在 1–3 范围内', () {
    for (final q in all) {
      final l = q['level'] as int;
      expect(l >= 1 && l <= 3, isTrue, reason: q['id'] as String);
      expect(q['difficulty'], l, reason: q['id'] as String);
    }
  });

  test('知识点前缀须为 chemistry，且均属第二单元', () {
    for (final q in all) {
      final kp = (q['knowledgePoints'] as List).first as String;
      expect(
        kp.startsWith('chemistry.g9.v1.u02.'),
        isTrue,
        reason: q['id'] as String,
      );
    }
  });
}
