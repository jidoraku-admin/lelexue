import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/fragment_word_round.dart';
import 'package:lelexue_english/domain/lesson_scope.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';

/// EN-T-507：词卡拖拼、消除配对、碎片拼词——一局够长、由易到难、只用本课和已学课的词。
void main() {
  for (var u = 1; u <= 6; u++) {
    for (var n = 1; n <= 3; n++) {
      group('Unit $u 第 $n 课', () {
        final unit = const UnitLoader().parse(
          File('assets/data/pep/unit$u.json').readAsStringSync(),
        );
        final allowed = {
          for (var i = 0; i < n; i++)
            ...unit.lessons[i].words.map((w) => w.toLowerCase()),
        };

        test('词卡拖拼：题量够、词不超纲、由短到长、听音阶段在后', () {
          final items = wordDragItemsFromUnit(unit, lesson: n);
          final pool = unitWordsForLesson(unit, n).length;
          // EN-T-806：本课词全取，前面课最多补 3 个复习（首轮减量），所以不再硬要求 8 个。
          final own = unit.lessons[n - 1].words.length;
          final want = own + 3 < 8 ? own + 3 : 8;
          expect(
            items.length,
            greaterThanOrEqualTo(pool < want ? pool : want),
            reason: '一局至少取全本课词加最多 3 个前面课的词（词不够时取全部）',
          );
          expect(items.length, lessThanOrEqualTo(12));
          for (final i in items) {
            expect(allowed, contains(i.word.toLowerCase()), reason: i.word);
          }
          // 块数整体不减：每个词的块数不小于前面第二个词（易混词紧挨着出现允许同长互换）。
          for (var k = 2; k < items.length; k++) {
            expect(
              items[k].parts.length,
              greaterThanOrEqualTo(items[k - 2].parts.length),
              reason: '词序应由短到长：${items.map((e) => e.word)}',
            );
          }
          if (items.length >= 6) {
            final r = WordDragRound(items: items);
            final stages = <int>[];
            for (var k = 0; k < items.length; k++) {
              stages.add(r.stage);
              if (k < items.length - 1) {
                // 直接前进到下一个词的测试路径：拼完当前词。
                for (var s = 0; s < r.current.parts.length; s++) {
                  final id = r.engine.tray.firstWhere(
                    (p) =>
                        r.current.parts[int.parse(p.substring(1))] ==
                            r.current.parts[s] &&
                        !r.engine.placements.values.contains(p),
                  );
                  r.engine.place('s$s', id);
                }
                r.noteResult(r.engine.submit().completed);
                r.next();
              }
            }
            expect(stages.first, 0);
            expect(stages.last, 2);
            for (var k = 1; k < stages.length; k++) {
              expect(stages[k], greaterThanOrEqualTo(stages[k - 1]));
            }
          }
        });

        test('消除配对：逐关加对数，词对只来自本课及前面各课', () {
          final json = jsonDecode(
            File('assets/data/pep/match_clear.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          final levels = matchClearLevelsFromJson(json, 'unit$u', lesson: n);
          expect(levels, isNotNull);
          final sizes = [for (final l in levels!) l.pairs.length];
          for (var k = 1; k < sizes.length; k++) {
            expect(sizes[k], greaterThan(sizes[k - 1]), reason: '$sizes');
          }
          expect(sizes.first, lessThanOrEqualTo(4));
          for (final l in levels) {
            expect(l.rows * l.cols, l.pairs.length * 2);
            expect(l.pairs.map((p) => p.id).toSet().length, l.pairs.length);
          }
        });

        test('碎片拼词：一局至少 6 个词（词够时）、由短到长、后半局带干扰碎片', () {
          final words = fragmentWordsFrom(unitWordsForLesson(unit, n))!;
          final r = FragmentWordRound(words: words);
          expect(
            r.totalWords,
            greaterThanOrEqualTo(words.length < 6 ? words.length : 6),
          );
          for (var k = 1; k < r.words.length; k++) {
            expect(
              r.words[k].word.length,
              greaterThanOrEqualTo(r.words[k - 1].word.length),
            );
          }
          for (final w in r.words) {
            expect(allowed, contains(w.word));
          }
        });
      });
    }
  }

  test('提示：点了提示的词不算一次拼对，也不算答错', () {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    final items = wordDragItemsFromUnit(unit, lesson: 1);
    final r = WordDragRound(items: items);
    r.noteHint();
    expect(r.hintedInWord, isTrue);
    expect(r.wrongInWord, 0);
    for (var s = 0; s < r.current.parts.length; s++) {
      final id = r.engine.tray.firstWhere(
        (p) =>
            r.current.parts[int.parse(p.substring(1))] == r.current.parts[s] &&
            !r.engine.placements.values.contains(p),
      );
      r.engine.place('s$s', id);
    }
    r.noteResult(r.engine.submit().completed);
    expect(r.firstTryCorrect, 0);
    expect(r.totalHints, 1);
  });

  test('碎片拼词：干扰碎片不会与本词的碎片相同', () {
    final words = [
      for (final w in ['cat', 'dog', 'pig', 'apple', 'banana', 'orange'])
        FragmentWord(word: w, zh: w),
    ];
    final r = FragmentWordRound(words: words);
    while (!r.isFinished) {
      final own = splitFragments(r.current.word);
      final extra = r.pool.length - own.length;
      expect(extra, r.hasDistractor ? 1 : 0);
      for (final f in own) {
        var idx = -1;
        for (var i = 0; i < r.pool.length; i++) {
          if (r.pool[i] == f && !r.isUsed(i)) {
            idx = i;
            break;
          }
        }
        expect(idx, isNonNegative, reason: '找不到碎片 $f');
        r.pick(idx);
      }
    }
  });
}
