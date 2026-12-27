import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/gate_round.dart';

// EN-T-674：机关门「再来一组」不会抽到和上一局完全相同的 4 扇门（至少 2 扇是新的）。
void main() {
  final json = jsonDecode(
    File('assets/data/pep/gate_doors.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var u = 1; u <= 6; u++) {
    test('unit$u：连续再来一组，每次都换掉至少 2 扇门', () {
      final bank = gateDoorsFromJson(json, 'unit$u');
      for (var seed = 0; seed < 40; seed++) {
        var prev = GateRound(bank, guards: 4, seed: seed, shuffleBank: true);
        for (var i = 1; i <= 3; i++) {
          final next = GateRound(
            bank,
            guards: 4,
            seed: seed * 7 + i,
            shuffleBank: true,
            avoidIds: [for (final d in prev.doors) d.id],
          );
          final a = prev.doors.map((d) => d.id).toSet();
          final b = next.doors.map((d) => d.id).toSet();
          expect(b.length, 4);
          expect(b.difference(a).length, greaterThanOrEqualTo(2));
          prev = next;
        }
      }
    });
  }
}
