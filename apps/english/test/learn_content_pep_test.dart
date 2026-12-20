import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/learn_content.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-288：讲解卡与答错讲解全部读 PEP 单元数据，六个单元都有入口。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('PEP unit$n 讲解卡读单元数据', () {
      final json = File('assets/data/pep/unit$n.json').readAsStringSync();
      final unit = const UnitLoader().parse(json);
      final c = learnContentForUnit(unit);
      expect(c, isNotNull);
      expect(c!.vocab.map((v) => v.en), unit.words.map((w) => w.en));
      for (final v in c.vocab) {
        expect(v.isComplete, isTrue, reason: v.en);
        for (final p in [v.imageAsset, v.audioAsset, v.slowAudioAsset]) {
          expect(File(p).existsSync(), isTrue, reason: p);
        }
      }
      expect(c.sentences, isNotEmpty);
      expect(c.grammar.length, unit.knowledgePoints.length);
      for (final k in ErrorKind.values) {
        expect(c.errorBank.lookup(k), isNotNull, reason: '$k');
      }
      expect(
        c.errorBank.lookup(ErrorKind.grammar)!.rule,
        contains(unit.knowledgePoints.first.name),
      );
    });
  }
}
