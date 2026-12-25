// CH-142：交叉填字线索与答案逐条核对（全部单元、每课与整单元词表）。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/crossword_session.dart';
import 'package:lelexue_chinese/domain/fragment_word_session.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';

import 'volume_paths.dart';

List<String> _chars(String w) => w.runes.map(String.fromCharCode).toList();

void main() {
  test('「汽笛」「风笛」线索各指向自己，且不露出对方', () {
    const words = ['风笛', '汽笛'];
    const ex = {'风笛': '「汽笛」含有「笛」字，可以接在「风笛」后面。', '汽笛': '「汽笛」含有「笛」字，可以接在「风笛」后面。'};
    final a = crosswordClue('风笛', ex, words);
    final b = crosswordClue('汽笛', ex, words);
    expect(a, isNot(b));
    for (final c in [a, b]) {
      expect(c.contains('风笛') || c.contains('汽笛'), isFalse);
    }
    expect(a, contains('「风」'));
    expect(b, contains('「汽」'));
  });

  test('核对清单：每个答案能从线索唯一推出（8 个单元，每课＋整单元）', () {
    final pat = RegExp(r'^(\d) 个字的词，第一个字是「(.)」(?:，最后一个字是「(.)」)?$');
    var checked = 0;
    for (var u = 1; u <= 8; u++) {
      final f = File('$testVolumeDir/chinese-unit$u-wordchain-items.json');
      if (!f.existsSync()) continue;
      final rounds = parseWordChainRounds(
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
      );
      final sets = <String, List<WordChainRound>>{
        '单元$u': rounds,
        for (final l in rounds.map((r) => r.lesson).toSet())
          '单元$u 第$l课': [
            for (final r in rounds)
              if (r.lesson == l) r,
          ],
      };
      sets.forEach((name, rs) {
        final words = fragmentWordsFromRounds(rs);
        final ex = explanationsFromRounds(rs);
        final clues = <String>{};
        for (final w in words) {
          final c = crosswordClue(w, ex, words);
          final tag = '$name「$w」线索：$c';
          for (final o in words) {
            expect(c.contains(o), isFalse, reason: '$tag 露出了「$o」');
          }
          expect(clues.add(c), isTrue, reason: '$tag 与别的词重复');
          final m = pat.firstMatch(c);
          if (m != null) {
            final hit = words.where((o) {
              final cs = _chars(o);
              return cs.length == int.parse(m[1]!) &&
                  cs.first == m[2] &&
                  (m[3] == null || cs.last == m[3]);
            });
            expect(hit.toList(), [w], reason: '$tag 不能唯一推出答案');
          }
          checked++;
        }
      });
    }
    expect(checked, greaterThan(50));
  });
}
