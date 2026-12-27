import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';

// EN-T-680：考场切磋——拼句式和摆放式不出同一句话；U1 摆放题库加到 10 条，两式摆放不重复、末式不缩水。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Map<String, dynamic> load(String f) =>
      jsonDecode(File('assets/data/pep/$f').readAsStringSync())
          as Map<String, dynamic>;

  for (var u = 1; u <= 6; u++) {
    test('U$u：拼句和摆放不重复同一句，两式摆放指令不重复', () async {
      final unit = await const UnitRepository().load(
        'assets/data/pep/unit$u.json',
      );
      final lp = load('listen_place.json');
      for (var seed = 0; seed < 20; seed++) {
        final r = examHallFromData(
          examJson: load('exam_hall.json'),
          unitKey: 'unit$u',
          unit: unit,
          unitJson: load('unit$u.json'),
          listenPlaceJson: lp,
          seed: seed * 10,
        )!;
        final sentences = <String>{
          for (final s in r.stages.whereType<SentenceBlocksStage>())
            for (final i in s.round.items) i.sentence,
        };
        final places = r.stages.whereType<ListenPlaceStage>().toList();
        final promptSets = [
          for (final p in places)
            {
              for (final i in p.round.items) ...[
                i.prompt,
                if (i.also != null) i.also!.prompt,
              ],
            },
        ];
        // 拼句题库小的单元（4 式共要 6 句 + 摆放要 8 条）不可能完全避开，限制重叠不超过 2 句。
        final shared = {
          for (final ps in promptSets) ...ps.intersection(sentences),
        };
        expect(
          shared.length,
          lessThanOrEqualTo(2),
          reason: 'U$u seed $seed $shared',
        );
        final pool = ((lp['units'] as Map)['unit$u'] as Map)['tasks'] as List;
        if (pool.length >= 8) {
          expect(
            promptSets[0].intersection(promptSets[1]),
            isEmpty,
            reason: 'U$u seed $seed 两式摆放',
          );
        }
        if (u == 1) {
          expect(places[0].round.items.length, 3);
          expect(places[1].round.items.length, greaterThanOrEqualTo(3));
        }
      }
    });
  }
}
