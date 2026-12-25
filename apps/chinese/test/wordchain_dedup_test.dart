import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-166：词语接龙不得有「接龙字+起始词+答案」完全相同的重复题（审计报告 2.3/2.6）。
void main() {
  test('各单元接龙题无完全重复（起始词+接龙字+答案相同）', () {
    for (var u = 1; u <= 8; u++) {
      final f = File(
          'assets/tongbian/g3a/chinese-unit$u-wordchain-items.json');
      if (!f.existsSync()) continue;
      final items = (jsonDecode(f.readAsStringSync())
              as Map<String, dynamic>)['items'] as List;
      final seen = <String, String>{};
      for (final q in items.cast<Map<String, dynamic>>()) {
        final stem = (q['stem'] as Map)['text'] as String;
        final opts = ((q['options'] as List)
                .cast<Map>()
                .map((o) => o['text'])
                .toList()
              ..sort())
            .join('|');
        final key = '$stem#$opts';
        expect(seen.containsKey(key), isFalse,
            reason: 'unit$u ${q['id']} 与 ${seen[key]} 重复');
        seen[key] = q['id'] as String;
      }
    }
  });
}
