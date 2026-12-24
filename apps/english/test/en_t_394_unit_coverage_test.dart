import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/fish_food_adapter.dart';
import 'package:lelexue_english/domain/sort_box_adapter.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/domain/triple_clear_adapter.dart';

Map<String, dynamic> _load(String f) =>
    jsonDecode(File('assets/data/pep/$f').readAsStringSync())
        as Map<String, dynamic>;

/// EN-T-394：四个新玩法在各单元的真实数据口径，每局至少 4–5 题（不够就报错，不静默缺课）。
void main() {
  for (var u = 1; u <= 6; u++) {
    final key = 'unit$u';
    test('$key：三合一消除 ≥3 组、听词收盒有组、找拼写错 ≥5 题', () {
      expect(tripleClearFromJson(_load('match_clear.json'), key), isNotNull);
      final box = sortBoxItemsFromJson(_load('guess_sort.json'), key);
      expect(box, isNotNull);
      expect(box!.length, greaterThanOrEqualTo(4));
      final spell = spellSpotItemsFromJson(_load('$key.json'), minCount: 5);
      expect(spell, isNotNull);
    });
  }

  test('Unit 4 水果：捞食材 ≥4 种食材（其余单元词表无食物词，页面给「敬请期待」）', () {
    final f = foodItemsFromJson(_load('unit4.json'), minCount: 4);
    expect(f, isNotNull);
  });
}
