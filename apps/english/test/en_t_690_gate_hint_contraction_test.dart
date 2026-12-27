import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';
import 'package:lelexue_english/ui/gate_page.dart';

// EN-T-690：机关门提示先拆开缩写再比较——「I'm five years old.」对「I am five year old.」要点出真正错的 year，
// 不再误诊成缩写本身（i / i'm）。
void main() {
  test('缩写不同写法：点名真正错的词', () {
    expect(
      gateGrammarHint("I'm five years old.", 'I am five year old.'),
      allOf(contains('year'), isNot(contains('「i」')), isNot(contains('「am」'))),
    );
    expect(
      gateGrammarHint("It's eight o'clock.", "It eight o'clock is."),
      contains('顺序'), // 词都对只是 is 挪了位置：这才是真错
    );
  });

  test('六单元所有门的语法错钥匙：提示点名的词确实是钥匙里错的那个，不是缩写', () {
    final json = jsonDecode(
      File('assets/data/pep/gate_doors.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      for (final d in gateDoorsFromJson(json, 'unit$u')) {
        final h = gateGrammarHint(d.answer, d.keys[2]);
        if (h.contains('顺序')) continue; // 顺序错没有点名的词
        final m = RegExp('「([^」]+)」').firstMatch(h);
        expect(m, isNotNull, reason: '${d.id} $h');
        final named = m!.group(1)!;
        expect(
          d.keys[2].toLowerCase(),
          contains(named),
          reason: '${d.id} 点名的词要在错钥匙里',
        );
        if (d.id == 'u6-door1' || d.id == 'u6-door4') {
          expect(named, 'year', reason: '${d.id} $h');
        }
      }
    }
  });
}
