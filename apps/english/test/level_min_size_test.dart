import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

void main() {
  test('EN-T-236③ 每个单元每关不少于 5 题', () {
    for (var n = 1; n <= 6; n++) {
      final unit = const UnitLoader().parse(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      );
      for (final l in unit.levels) {
        expect(
          l.questions.length,
          greaterThanOrEqualTo(5),
          reason: 'unit$n ${l.title}',
        );
      }
    }
  });
}
