import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PEP 三上题库补齐题型检查（EN-T-282，决定 0082）。
/// 校验 assets/data/pep/question_bank 下 complete_dialogue、listen_choose、
/// judge_passage、transform 四类题：id 唯一、知识点属于本单元且每点都有题、
/// 听选题音频键（正常与慢速）存在、选择题选项不重复且答案下标有效。
void main() {
  const types = [
    'complete_dialogue',
    'listen_choose',
    'judge_passage',
    'transform',
  ];
  final audio = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>)
      .keys
      .toSet();
  final manifest = jsonDecode(
    File('../../docs/data/english-pep-g3a-audio-manifest.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  // 题干音频键（听选题 stem.audio）不在清单收集范围内：Swim! 尚无音频，
  // 待音频工作流补收题干键后生成，生成后从此处删除（PR #5451 留痕）。
  const stemAudioGap = {'Swim!'};
  final audioPending = manifest['generated'] == true
      ? <String>{...stemAudioGap}
      : {
          ...stemAudioGap,
          ...(manifest['words'] as List).cast<String>(),
          ...(manifest['sentences'] as List).cast<String>(),
        };

  for (var n = 1; n <= 6; n++) {
    final unit = jsonDecode(
      File('assets/data/pep/unit$n.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final kpIds = [
      for (final k in unit['knowledgePoints'] as List)
        (k as Map)['id'] as String,
    ];
    final lessonCount = (unit['lessons'] as List).length;

    for (final type in types) {
      group('PEP Unit $n $type', () {
        final bank = jsonDecode(
          File('assets/data/pep/question_bank/unit${n}_$type.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

        test('id 唯一且带本单元前缀，题型与文件一致', () {
          expect(bank['itemType'], type);
          expect(qs, isNotEmpty);
          expect(qs.map((q) => q['id']).toSet().length, qs.length);
          for (final q in qs) {
            expect(q['itemType'], type);
            expect(
              (q['id'] as String).startsWith(
                'english.g3.pep.u${n.toString().padLeft(2, '0')}.',
              ),
              isTrue,
              reason: q['id'] as String,
            );
          }
        });

        test('每个知识点都有题，知识点与课序号合法', () {
          for (final kp in kpIds) {
            expect(
              qs.where((q) => (q['knowledgePoints'] as List).contains(kp)),
              isNotEmpty,
              reason: kp,
            );
          }
          for (final q in qs) {
            for (final kp in q['knowledgePoints'] as List) {
              expect(kpIds, contains(kp));
            }
            expect(q['lesson'], inInclusiveRange(1, lessonCount));
          }
        });

        test('字段齐全，星级 1-3，状态为 draft，来源为自写', () {
          for (final q in qs) {
            for (final f in [
              'stem',
              'answer',
              'explanation',
              'source',
              'level',
              'difficulty',
            ]) {
              expect(q[f], isNotNull, reason: '${q['id']} 缺 $f');
            }
            expect(q['level'], inInclusiveRange(1, 3));
            expect(q['difficulty'], inInclusiveRange(1, 5));
            expect(q['status'], 'draft');
            expect(q['validation'], 'not_checked');
            expect((q['source'] as Map)['origin'], 'original');
          }
        });

        test('答案可判题', () {
          for (final q in qs) {
            final a = q['answer'] as Map;
            if (type == 'transform') {
              expect(a['kind'], 'text');
              expect(a['accepted'], isNotEmpty, reason: q['id'] as String);
            } else {
              expect(a['kind'], 'choice');
              final opts = [
                for (final o in q['options'] as List)
                  (o as Map)['text'] as String,
              ];
              expect(opts.length, greaterThanOrEqualTo(2));
              expect(opts.toSet().length, opts.length,
                  reason: q['id'] as String);
              expect(a['index'], inInclusiveRange(0, opts.length - 1));
            }
          }
        });

        if (type == 'listen_choose') {
          test('听选题音频键存在，且有慢速档', () {
            for (final q in qs) {
              final key = (q['stem'] as Map)['audio'] as String?;
              expect(key, isNotNull, reason: q['id'] as String);
              // 新词新句的配音由音频工作流补生成；清单 generated=false 期间，
              // 已列入清单但尚无音频的键不报错，生成后恢复逐条检查。
              if (!audio.contains(key) && audioPending.contains(key)) continue;
              expect(audio, contains(key), reason: q['id'] as String);
              if (!audio.contains('slow|$key') && audioPending.contains(key)) {
                continue;
              }
              expect(audio, contains('slow|$key'), reason: q['id'] as String);
            }
          });

          test('每个知识点 1、2 星都有听选题', () {
            for (final kp in kpIds) {
              final mine = qs.where(
                (q) => (q['knowledgePoints'] as List).contains(kp),
              );
              expect(mine.where((q) => q['level'] == 1), isNotEmpty,
                  reason: kp);
              expect(mine.where((q) => q['level'] == 2), isNotEmpty,
                  reason: kp);
            }
          });
        }
      });
    }
  }
}
