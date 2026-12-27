import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

// EN-T-590：考场每式 3 题，第三式（听音摆放）带双指令，比课内玩法更有「考」的味道。
void main() {
  test('6 个单元的考场：词卡拖拼 3 题、句子积木 2～3 题，听音摆放含双指令', () {
    const base = 'assets/data/pep';
    final exam = jsonDecode(
      File('$base/exam_hall.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final place = jsonDecode(
      File('$base/listen_place.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final key in ['unit1', 'unit2', 'unit3', 'unit4', 'unit5', 'unit6']) {
      final src = File('$base/$key.json').readAsStringSync();
      final r = examHallFromData(
        examJson: exam,
        unitKey: key,
        unit: const UnitLoader().parse(src),
        unitJson: jsonDecode(src) as Map<String, dynamic>,
        listenPlaceJson: place,
      )!;
      expect(r.stageCount, 5, reason: key);
      final totals = <int>[];
      var doubled = false;
      for (final s in r.stages) {
        totals.add(s.total);
        // 最后一式（听音摆放）带双指令。
        if (s == r.stages.last && s is ListenPlaceStage) {
          doubled = s.round.items.any((it) => it.also != null);
        }
      }
      expect(totals[0], greaterThanOrEqualTo(3), reason: '$key 拼词');
      // 句子积木受单元句子数限制（U2 只有 2 句可拼），至少 2 题。
      expect(totals[1], greaterThanOrEqualTo(2), reason: '$key 拼句');
      expect(totals.fold<int>(0, (a, b) => a + b), greaterThanOrEqualTo(8));
      expect(totals[2], greaterThanOrEqualTo(3), reason: '$key 摆放');
      expect(totals[4], greaterThanOrEqualTo(2), reason: '$key 双指令摆放');
      expect(doubled, isTrue, reason: '$key 第三式要有双指令');
    }
  });
}
