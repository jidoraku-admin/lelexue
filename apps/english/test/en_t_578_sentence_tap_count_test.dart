import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';

// EN-T-578：点词成句每课至少出 3 题（U5 L1 原来两句只有 2 个词被丢掉，只剩 1 题）。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/sentence_tap.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  for (var u = 1; u <= 6; u++) {
    for (var l = 1; l <= 2; l++) {
      test('U$u L$l 点词成句至少 3 题', () {
        final items = sentenceTapItemsFromJson(
          json,
          'unit$u',
          lesson: l,
          count: 10,
        );
        expect(items.length, greaterThanOrEqualTo(3));
      });
    }
  }
}
