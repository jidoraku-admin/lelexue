import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/lesson_scope.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';

// EN-T-469：课内玩法按课过滤——第 N 课只出本课和已学过各课的词句，不出现后面课的内容。
Map<String, dynamic> _json(String f) =>
    jsonDecode(File('assets/data/pep/$f.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final tap = _json('sentence_tap'), dlg = _json('dialogue_play');
  final clear = _json('match_clear');
  List items(Map<String, dynamic> j, int u, String key) =>
      ((j['units'] as Map)['unit$u'] as Map)[key] as List;

  test('scopeByLesson：本课在前、前面课补、后面课不出；没标课的算早已学过', () {
    final r = scopeByLesson<(String, int?)>(
      [('a', 1), ('b', 2), ('c', 3), ('d', null), ('e', 2)],
      2,
      (e) => e.$2,
    );
    expect(r.map((e) => e.$1).toSet(), {'a', 'b', 'e', 'd'});
    expect(r.take(2).map((e) => e.$2), [2, 2]);
    expect(scopeByLesson<int>([1, 2], null, (_) => 3), [1, 2]);
  });

  test('第 1～3 课、六个单元：点词成句、消除配对每一项都标了课号', () {
    for (var u = 4; u <= 6; u++) {
      for (final i in items(tap, u, 'items')) {
        expect(lessonTagOf(i), isNotNull, reason: '点词成句 $i');
      }
      for (final i in items(clear, u, 'pairs')) {
        expect(lessonTagOf(i), isNotNull, reason: '消除配对 $i');
      }
    }
    for (var u = 1; u <= 3; u++) {
      for (final i in items(tap, u, 'items')) {
        expect(lessonTagOf(i), isNotNull, reason: '点词成句 $i');
      }
      for (final i in items(clear, u, 'pairs')) {
        expect(lessonTagOf(i), isNotNull, reason: '消除配对 $i');
      }
      for (final i in items(dlg, u, 'scenes')) {
        expect(lessonTagOf(i), isNotNull, reason: '对话摆演 $i');
      }
    }
  });

  for (var u = 1; u <= 3; u++) {
    for (var n = 1; n <= 3; n++) {
      test('Unit $u 第 $n 课：四种玩法都不出现后面课的内容', () {
        final unit = const UnitLoader().parse(
          File('assets/data/pep/unit$u.json').readAsStringSync(),
        );
        final allowed = {for (var i = 0; i < n; i++) ...unit.lessons[i].words};
        for (var seed = 0; seed < 6; seed++) {
          final words = wordDragItemsFromUnit(
            unit,
            seed: seed,
            count: 99,
            lesson: n,
          );
          expect(words, isNotEmpty);
          for (final w in words) {
            expect(allowed, contains(w.word), reason: '词卡拖拼 ${w.word}');
          }

          final tagOfSentence = {
            for (final i in items(tap, u, 'items')) i['id']: i['lesson'],
          };
          final ss = sentenceTapItemsFromJson(
            tap,
            'unit$u',
            seed: seed,
            count: 99,
            lesson: n,
          );
          expect(ss, isNotEmpty);
          for (final s in ss) {
            expect(
              tagOfSentence[s.id] as int,
              lessThanOrEqualTo(n),
              reason: s.en,
            );
          }

          final tagOfScene = {
            for (final i in items(dlg, u, 'scenes')) i['title']: i['lesson'],
          };
          final sc = dialogueScenesFromJson(
            dlg,
            'unit$u',
            seed: seed,
            count: 99,
            lesson: n,
          );
          expect(sc, isNotEmpty);
          for (final s in sc) {
            expect(
              tagOfScene[s.title] as int,
              lessThanOrEqualTo(n),
              reason: s.title,
            );
          }

          final tagOfPair = {
            for (final i in items(clear, u, 'pairs')) i['en']: i['lesson'],
          };
          final mc = matchClearFromJson(clear, 'unit$u', lesson: n, seed: seed);
          expect(mc, isNotNull, reason: '消除配对 unit$u 第$n课能铺满棋盘');
          expect(mc!.pairs.length, mc.rows * mc.cols ~/ 2);
          for (final p in mc.pairs) {
            expect(tagOfPair[p.id] as int, lessThanOrEqualTo(n), reason: p.en);
          }
        }
      });
    }
  }

  for (var u = 4; u <= 6; u++) {
    for (var n = 1; n <= 3; n++) {
      test('Unit $u 第 $n 课：词卡拖拼、点词成句、消除配对不出现后面课的内容', () {
        final unit = const UnitLoader().parse(
          File('assets/data/pep/unit$u.json').readAsStringSync(),
        );
        final allowed = {for (var i = 0; i < n; i++) ...unit.lessons[i].words};
        for (var seed = 0; seed < 6; seed++) {
          final words = wordDragItemsFromUnit(
            unit,
            seed: seed,
            count: 99,
            lesson: n,
          );
          expect(words, isNotEmpty);
          for (final w in words) {
            expect(allowed, contains(w.word), reason: '词卡拖拼 ${w.word}');
          }
          final tagOfSentence = {
            for (final i in items(tap, u, 'items')) i['id']: i['lesson'],
          };
          for (final s in sentenceTapItemsFromJson(
            tap,
            'unit$u',
            seed: seed,
            count: 99,
            lesson: n,
          )) {
            expect(tagOfSentence[s.id] as int, lessThanOrEqualTo(n),
                reason: s.en);
          }
          final tagOfPair = {
            for (final i in items(clear, u, 'pairs')) i['en']: i['lesson'],
          };
          final mc = matchClearFromJson(clear, 'unit$u', lesson: n, seed: seed);
          expect(mc, isNotNull, reason: '消除配对 unit$u 第$n课能铺满棋盘');
          for (final p in mc!.pairs) {
            expect(tagOfPair[p.id] as int, lessThanOrEqualTo(n), reason: p.en);
          }
        }
      });
    }
  }

  test('本课内容在前：Unit 1 第 3 课点词成句先出本课句', () {
    final ss = sentenceTapItemsFromJson(tap, 'unit1', count: 1, lesson: 3);
    expect(ss.single.en, 'We can share.');
  });

  test('不给课号时行为不变（整单元）', () {
    final all = sentenceTapItemsFromJson(tap, 'unit1', count: 99);
    final l3 = sentenceTapItemsFromJson(tap, 'unit1', count: 99, lesson: 3);
    expect(l3.length, all.length);
  });
}
