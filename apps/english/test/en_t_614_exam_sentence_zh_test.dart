import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_gloss.dart';

// EN-T-614：考场结算里每个整句都给中文，不再落到「跟着读一读」。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('U$n 每个考场句子都有整句中文', () {
      final u = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final s in (u['sentences'] as List)) {
        for (final part in (s as String).split('/')) {
          final t = part.trim();
          if (t.contains('___')) continue;
          final e = examLearnedExplanation(
            t,
            unitJson: u,
            listenPlaceJson: const {},
            unitKey: 'unit$n',
          );
          expect(e, contains('的意思是「'), reason: '$t -> $e');
        }
      }
    });
  }
}
