import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';

// EN-T-656：机关门——每单元 6 扇门，一局随机抽 4 扇，换种子换一批；每扇门的门词在本单元词表里。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/gate_doors.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var u = 1; u <= 6; u++) {
    test('unit$u：6 扇门、抽 4 扇、不同种子抽到不同的一批', () {
      final bank = gateDoorsFromJson(json, 'unit$u');
      expect(bank.length, 6);
      final unit = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final words = {for (final w in unit['words'] as List) (w as Map)['en']};
      for (final d in bank) {
        expect(words, contains(d.word), reason: d.id);
        expect(d.keys.toSet().length, d.keys.length, reason: d.id);
        expect(d.keys.length, 3, reason: d.id);
      }
      final seen = <String>{};
      for (var seed = 0; seed < 12; seed++) {
        final r = GateRound(bank, guards: 4, seed: seed, shuffleBank: true);
        expect(r.doors.length, 4);
        expect(r.doors.map((d) => d.id).toSet().length, 4);
        seen.add(r.doors.map((d) => d.id).join(','));
      }
      expect(seen.length, greaterThan(3), reason: '每局抽到的门应有变化');
    });
  }
}
