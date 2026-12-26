// CH-166：真题库（unit1～8 句中选词 + 举一反三）洗牌后，答案位置不扎堆。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';

import 'volume_paths.dart';

void main() {
  test('CH-166：真题库洗牌后各答案位置占比不扎堆（按选项数分别算）', () {
    final byLen = <int, List<int>>{};
    var total = 0;
    for (var n = 1; n <= 8; n++) {
      final data = ChineseUnitData.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-unit$n.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      for (final cfg in [
        buildSentenceFillConfig(data, (a) {}),
        buildTransferConfig(data, (a) {}),
      ]) {
        for (final q in cfg.questions) {
          final idx = q.options.indexWhere((o) => o.id == q.answer.id);
          expect(idx, isNonNegative);
          final l = byLen.putIfAbsent(
            q.options.length,
            () => List.filled(q.options.length, 0),
          );
          l[idx]++;
          total++;
        }
      }
    }
    expect(total, greaterThan(300));
    byLen.forEach((len, counts) {
      final sum = counts.reduce((a, b) => a + b);
      if (sum < 60) return;
      for (final c in counts) {
        expect(
          c / sum,
          inInclusiveRange(1 / len - 0.15, 1 / len + 0.15),
          reason: '$len 选项 $counts',
        );
      }
    });
  });
}
