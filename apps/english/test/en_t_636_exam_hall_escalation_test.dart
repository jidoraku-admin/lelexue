import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

// EN-T-636：考场切磋每单元 5 式、约 12–16 题，拼句后半场取长句，前后式拼句不重复出题。
void main() {
  const base = 'assets/data/pep';
  final exam = jsonDecode(
    File('$base/exam_hall.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final place = jsonDecode(
    File('$base/listen_place.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (var n = 1; n <= 6; n++) {
    test('unit$n：5 式、越考越难、拼句不重复出题', () {
      final src = File('$base/unit$n.json').readAsStringSync();
      final r = examHallFromData(
        examJson: exam,
        unitKey: 'unit$n',
        unit: const UnitLoader().parse(src),
        unitJson: jsonDecode(src) as Map<String, dynamic>,
        listenPlaceJson: place,
      )!;
      expect(r.stageCount, 5);
      expect(
        [for (final s in r.stages) s.kind],
        [
          'word_drag',
          'sentence_blocks',
          'listen_place',
          'sentence_blocks',
          'listen_place',
        ],
      );
      final easy = (r.stages[1] as SentenceBlocksStage).round.items;
      final hard = (r.stages[3] as SentenceBlocksStage).round.items;
      double avg(Iterable<int> xs) => xs.reduce((a, b) => a + b) / xs.length;
      expect(
        avg(hard.map((i) => i.chunks.length)),
        greaterThan(avg(easy.map((i) => i.chunks.length))),
      );
      final sentences = [...easy, ...hard].map((i) => i.sentence).toList();
      expect(sentences.toSet().length, sentences.length);
      expect(
        r.stages.fold<int>(0, (a, s) => a + s.total),
        greaterThanOrEqualTo(12),
      );
    });
  }
}
