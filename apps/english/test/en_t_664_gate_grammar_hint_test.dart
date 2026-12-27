import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';
import 'package:lelexue_english/ui/gate_page.dart';

// EN-T-664：机关门语法错时，提示说出钥匙里哪一处和门牌对不上（词形/顺序/多少了词），不再只说「句型不一样」，也不给出正确写法。
void main() {
  test('三类语法错各有具体提示，且不含正确钥匙', () {
    expect(
      gateGrammarHint('I like apples.', 'I likes apples.'),
      contains('likes'),
    );
    expect(
      gateGrammarHint("It's a yellow duck.", "It's a duck yellow."),
      contains('顺序'),
    );
    expect(
      gateGrammarHint("I'm five years old.", 'I am five year old.'),
      contains('多了或少了'),
    );
  });

  test('六单元所有门的语法错钥匙提示都具体、不泄露答案', () {
    final json = jsonDecode(
      File('assets/data/pep/gate_doors.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      for (final d in gateDoorsFromJson(json, 'unit$u')) {
        final h = gateGrammarHint(d.answer, d.keys[2]);
        expect(h, isNot(contains('句型不一样')), reason: d.id);
        expect(h, isNot(contains(d.answer)), reason: d.id);
        expect(h.length, greaterThan(10), reason: d.id);
      }
    }
  });
}
