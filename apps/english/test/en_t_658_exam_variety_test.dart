import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';

// EN-T-658：考场切磋——听音摆放的两式不重复指令、词题取较长的词、不同种子出不同的题。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Map<String, dynamic> load(String f) =>
      jsonDecode(File('assets/data/pep/$f').readAsStringSync())
          as Map<String, dynamic>;

  for (var u = 1; u <= 6; u++) {
    test('U$u：两式听音摆放指令不重复，摆放题库扩容（U1 课本只有 5 句）', () async {
      final unit = await const UnitRepository().load(
        'assets/data/pep/unit$u.json',
      );
      final lp = load('listen_place.json');
      expect(
        ((lp['units'] as Map)['unit$u'] as Map)['tasks'] as List,
        hasLength(greaterThanOrEqualTo(u == 1 ? 5 : 6)),
      );
      final firsts = <String>{};
      for (var seed = 0; seed < 8; seed++) {
        final r = examHallFromData(
          examJson: load('exam_hall.json'),
          unitKey: 'unit$u',
          unit: unit,
          unitJson: load('unit$u.json'),
          listenPlaceJson: lp,
          seed: seed * 10,
        )!;
        final places = r.stages.whereType<ListenPlaceStage>().toList();
        expect(places.length, 2);
        Set<String> prompts(ListenPlaceStage s) => {
          for (final i in s.round.items) ...[
            i.prompt,
            if (i.also != null) i.also!.prompt,
          ],
        };
        final a = prompts(places[0]), b = prompts(places[1]);
        // 总数够（单元题库 ≥8）时完全不重复；否则至少一半是新指令。
        final total = ((lp['units'] as Map)['unit$u'] as Map)['tasks'] as List;
        if (total.length >= 8) {
          expect(a.intersection(b), isEmpty, reason: 'U$u seed $seed');
        } else {
          // 题库不够 8 条时，没出过的指令全部用上。
          expect(
            b.difference(a).length,
            greaterThanOrEqualTo(total.length - a.length),
            reason: 'U$u seed $seed',
          );
        }
        firsts.add(prompts(places[0]).join('|'));
      }
      expect(firsts.length, greaterThan(1), reason: '不同种子应出不同的摆放题');
    });
  }
}
