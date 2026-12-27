import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/guess_sort_adapter.dart';

// EN-T-606：分拣篮每单元 3 组递增（最后一组 3 个篮子），词都取自本单元词表，课本外的单数/双数篮不再出现。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/guess_sort.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var n = 1; n <= 6; n++) {
    test('unit$n：3 组，末组 3 个篮子，词都在本单元词表里', () {
      final sets = sortSetsFromJson(json, 'unit$n');
      expect(sets.length, 3);
      expect(sets.last.groups.length, 3);
      final u = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final words = {
        for (final w in u['words'] as List) '${(w as Map)['en']}'.toLowerCase(),
      };
      for (final s in sets) {
        for (final i in s.items) {
          expect(
            words,
            contains(i.word.toLowerCase()),
            reason: '${s.id} ${i.word}',
          );
          expect(i.hint, isNotEmpty, reason: '${s.id} ${i.word}');
        }
        expect(s.title.contains('单数') || s.title.contains('双数'), isFalse);
      }
    });
  }

  // EN-T-630：每单元篮数统一 2→2→3；做事的词不进身体部位篮；fox 不放进「凶猛的」。
  for (var n = 1; n <= 6; n++) {
    test('unit$n：篮数 2→2→3，无歧义归属', () {
      final sets = sortSetsFromJson(json, 'unit$n');
      expect(sets.map((s) => s.groups.length).toList(), [2, 2, 3]);
      for (final s in sets) {
        for (final i in s.items) {
          expect(i.word, isNot('fox'), reason: s.id);
          if (n == 1 && {'smile', 'share', 'help'}.contains(i.word)) {
            expect(i.group, 'act', reason: '${s.id} ${i.word}');
          }
        }
      }
    });
  }
}
