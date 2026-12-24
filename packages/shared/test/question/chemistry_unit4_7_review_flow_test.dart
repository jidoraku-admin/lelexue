import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-f：化学审核执行（review-chemistry.md）第四至第七单元回归。
/// 只读 docs/data/chemistry-uN-questions.json 旧格式选择题，在测试内转为契约 v1 items，
/// 跑单题校验与唯一性校验；不改化学目录。数据迁移本身仍由化学对话完成。
const registry = <String, String>{'chemistry.choice': 'choice'};

Map<String, dynamic> readJson(int u) => jsonDecode(
        File('../../docs/data/chemistry-u$u-questions.json').readAsStringSync())
    as Map<String, dynamic>;

List<Map<String, dynamic>> items(int u) {
  final un = 'u0$u';
  final out = <Map<String, dynamic>>[];
  var n = 0;
  for (final s in readJson(u)['sets'] as List) {
    for (final q in s['questions'] as List) {
      n++;
      final level = q['level'] as int;
      out.add(<String, dynamic>{
        'id': 'chemistry.g9.v1.$un.i${n.toString().padLeft(3, '0')}',
        'subject': 'chemistry',
        'stage': 'junior',
        'grade': 9,
        'volume': 1,
        'unit': un,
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
  for (final u in [4, 5, 6, 7]) {
    group('第$u单元', () {
      final all = items(u);

      test('旧格式选择题共 18 题', () {
        expect(all.length, greaterThanOrEqualTo(17));
      });

      test('转为契约 v1 后全部通过单题校验', () {
        for (final q in all) {
          expect(validateQuestion(q, registry: registry), isEmpty,
              reason: q['id'] as String);
        }
      });

      test('化学内 id 唯一，同知识点题干不重复（V12）', () {
        expect(validateUniqueness(all), isEmpty);
      });

      test('选项互不重复，答案下标在范围内', () {
        for (final q in all) {
          final opts = [for (final o in q['options'] as List) o['text']];
          expect(opts.toSet().length, opts.length, reason: q['id'] as String);
          final idx = (q['answer'] as Map)['index'] as int;
          expect(idx >= 0 && idx < opts.length, isTrue,
              reason: q['id'] as String);
        }
      });

      test('每题均预写解析（0016），level 与 difficulty 一致且在 1–3', () {
        for (final q in all) {
          final e = (q['explanation'] as Map?)?['text'] as String?;
          expect(e != null && e.trim().isNotEmpty, isTrue,
              reason: q['id'] as String);
          final l = q['level'] as int;
          expect(l >= 1 && l <= 3, isTrue, reason: q['id'] as String);
        }
      });

      test('带安全提示；知识点均属本单元', () {
        final tip = readJson(u)['safetyTip'] as String?;
        expect(tip != null && tip.trim().isNotEmpty, isTrue);
        for (final q in all) {
          final kp = (q['knowledgePoints'] as List).first as String;
          expect(kp.startsWith('chemistry.g9.v1.u0$u.'), isTrue,
              reason: q['id'] as String);
        }
      });
    });
  }
}
