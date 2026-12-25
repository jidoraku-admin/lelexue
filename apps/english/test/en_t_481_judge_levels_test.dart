import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_complete_dialogue.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/judge_transform.dart';

// EN-T-481：补全对话、句型转换的题目 level 必须被判题接受（2 或 3），
// 否则选对也会显示「再想想」。逐题用标准答案走一遍判题，六个单元全覆盖。
List<Map<String, dynamic>> _load(String f) {
  final d = jsonDecode(
    File('assets/data/pep/question_bank/$f').readAsStringSync(),
  );
  final list = d is List ? d : ((d['questions'] ?? d['items']) as List);
  return [for (final q in list) q as Map<String, dynamic>];
}

void main() {
  for (var u = 1; u <= 6; u++) {
    test('Unit $u 补全对话：标准答案全部判对', () {
      for (final q in _load('unit${u}_complete_dialogue.json')) {
        final opts = (q['options'] as List).length;
        final idx = (q['answer'] as Map)['index'] as int;
        final j = judgeCompleteDialogue(
          answerIndex: idx,
          chosen: idx,
          optionCount: opts,
          level: q['level'] as int,
        );
        expect(
          j.verdict,
          JudgeVerdict.correct,
          reason: '${q['id']} level=${q['level']}',
        );
      }
    });

    test('Unit $u 句型转换：标准答案全部判对', () {
      for (final q in _load('unit${u}_transform.json')) {
        final a = q['answer'] as Map;
        final level = q['level'] as int;
        final j = a['kind'] == 'text'
            ? judgeTransformText(
                accepted: [for (final x in a['accepted'] as List) x as String],
                input: (a['accepted'] as List).first as String,
                level: level,
              )
            : judgeTransformSequence(
                order: [for (final x in a['order'] as List) x as String],
                chosen: [for (final x in a['order'] as List) x as String],
                level: level,
              );
        expect(
          j.verdict,
          JudgeVerdict.correct,
          reason: '${q['id']} level=$level',
        );
      }
    });
  }
}
