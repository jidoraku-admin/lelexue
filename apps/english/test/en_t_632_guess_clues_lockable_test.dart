import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/picture_guess_round.dart';

// EN-T-632：20 个问题每单元每张卡，照提示问，4 问内必能锁定唯一一张（不用靠猜）。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/guess_clues.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var n = 1; n <= 6; n++) {
    test('unit$n：每张卡照提示 4 问内锁定', () {
      final g = guessCluesFromJson(json, 'unit$n');
      expect(g.cards.length, inInclusiveRange(6, 8));
      for (final secret in g.cards) {
        final r = PictureGuessRound(
          cards: g.cards,
          questions: g.questions,
          secretIndex: g.cards.indexOf(secret),
        );
        while (r.alive.length > 1 && r.canAsk) {
          final h = r.hint();
          expect(h, isNotNull, reason: 'unit$n $secret 没有可用的区分题');
          r.ask(h!);
        }
        expect(r.alive, {secret}, reason: 'unit$n $secret');
        expect(r.asked, lessThanOrEqualTo(4), reason: 'unit$n $secret');
      }
    });
    test('unit$n：提问「是」的卡片都在本单元卡里', () {
      final g = guessCluesFromJson(json, 'unit$n');
      for (final q in g.questions) {
        expect(g.cards.toSet().containsAll(q.yes), isTrue, reason: q.text);
      }
    });
  }
}
