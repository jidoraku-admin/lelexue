import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart';

/// 听选题数据检查（WBS 9.2，英语-32）。
void main() {
  for (final n in [1, 2, 3]) {
    group('Unit $n', () {
      final bank = jsonDecode(
        File('assets/data/question_bank/unit${n}_listen_choose.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final audio = (jsonDecode(
        File('assets/audio/audio_index.json').readAsStringSync(),
      ) as Map<String, dynamic>).keys.toSet();
      final unit = jsonDecode(
        File('assets/data/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final kpIds = [
        for (final k in unit['knowledgePoints'] as List)
          (k as Map)['id'] as String,
      ];
      final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

      test('Unit $n 题目 id 唯一，题型为 listen_choose', () {
        expect(qs.map((q) => q['id']).toSet().length, qs.length);
        for (final q in qs) {
          expect(q['itemType'], 'listen_choose');
        }
      });

      test('Unit $n 每个知识点有题，且 1、2 星都覆盖', () {
        for (final kp in kpIds) {
          final mine = qs.where(
            (q) => (q['knowledgePoints'] as List).contains(kp),
          );
          expect(mine.where((q) => q['level'] == 1), isNotEmpty, reason: kp);
          expect(mine.where((q) => q['level'] == 2), isNotEmpty, reason: kp);
        }
      });

      test('Unit $n 字段齐全，知识点编码合法，星级只用 1、2', () {
        for (final q in qs) {
          for (final f in [
            'stem',
            'options',
            'answer',
            'explanation',
            'source',
            'knowledgePoints',
            'level',
            'difficulty',
          ]) {
            expect(q[f], isNotNull, reason: '${q['id']} 缺 $f');
          }
          for (final kp in q['knowledgePoints'] as List) {
            expect(kKnowledgeCodePattern.hasMatch(kp as String), isTrue);
            expect(kpIds, contains(kp));
          }
          expect([1, 2], contains(q['level']));
          expect((q['difficulty'] as int), inInclusiveRange(1, 5));
          expect(q['status'], 'draft');
          expect(q['validation'], 'not_checked');
        }
      });

      test('Unit $n 音频键存在于音频索引，答案可判题，选项不重复', () {
        for (final q in qs) {
          final a = (q['stem'] as Map)['audio'] as String?;
          expect(a, isNotNull, reason: q['id'] as String);
          expect(audio, contains(a), reason: q['id'] as String);
          final opts = [
            for (final o in q['options'] as List) (o as Map)['text'] as String,
          ];
          expect(opts.toSet().length, opts.length, reason: q['id'] as String);
          final idx = (q['answer'] as Map)['index'] as int;
          expect((q['answer'] as Map)['kind'], 'choice');
          final j = judgeListenChoose(
            answerIndex: idx,
            chosen: idx,
            optionCount: opts.length,
            hasAudio: true,
          );
          expect(j.verdict, JudgeVerdict.correct, reason: q['id'] as String);
        }
      });

      test('Unit $n 正确答案位置不固定', () {
        expect(
          qs.map((q) => (q['answer'] as Map)['index']).toSet().length,
          greaterThan(1),
        );
      });

      test('Unit $n 解析与来源按模板填写', () {
        for (final q in qs) {
          expect(
            ((q['explanation'] as Map)['text'] as String).trim(),
            isNotEmpty,
          );
          final s = q['source'] as Map;
          expect(s['origin'], 'original');
          expect(s['reference'] as String, startsWith('人工编写，题型参考：'));
        }
      });
    });
  }

  // Unit 4、5、6 示范音尚未生成（WBS 9.6），此处只检查结构与判题，不检查音频索引。
  for (final n in [4, 5, 6]) {
    group('Unit $n', () {
      final bank = jsonDecode(
        File('assets/data/question_bank/unit${n}_listen_choose.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final unit = jsonDecode(
        File('assets/data/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final kpIds = [
        for (final k in unit['knowledgePoints'] as List)
          (k as Map)['id'] as String,
      ];
      final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

      test('Unit $n id 唯一，每个知识点 1、2 星都有题，答案可判题', () {
        expect(qs.map((q) => q['id']).toSet().length, qs.length);
        for (final kp in kpIds) {
          final mine = qs.where(
            (q) => (q['knowledgePoints'] as List).contains(kp),
          );
          expect(mine.where((q) => q['level'] == 1), isNotEmpty, reason: kp);
          expect(mine.where((q) => q['level'] == 2), isNotEmpty, reason: kp);
        }
        for (final q in qs) {
          expect(q['itemType'], 'listen_choose');
          expect((q['stem'] as Map)['audio'] as String, isNotEmpty);
          final opts = [
            for (final o in q['options'] as List) (o as Map)['text'] as String,
          ];
          expect(opts.toSet().length, opts.length, reason: q['id'] as String);
          final idx = (q['answer'] as Map)['index'] as int;
          final j = judgeListenChoose(
            answerIndex: idx,
            chosen: idx,
            optionCount: opts.length,
            hasAudio: true,
          );
          expect(j.verdict, JudgeVerdict.correct, reason: q['id'] as String);
        }
        expect(
          qs.map((q) => (q['answer'] as Map)['index']).toSet().length,
          greaterThan(1),
        );
      });
    });
  }
}
