import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/spot_items.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';

import 'volume_paths.dart';

// CH-137：连线每组最多 12 张牌（6 对），各单元都有不少于 4 篇找茬（总监验收口径）。
void main() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
          as Map<String, dynamic>;

  test('各单元连线组每组不超过 12 张牌', () {
    final groups = parseTextbookPointItems(
      read('chinese-g3a-textbook-point-items.json'),
    );
    var checked = 0;
    for (final g in groups) {
      final cfg = buildTextbookPointMatchConfig(g, (_) {});
      if (cfg == null) continue;
      checked++;
      expect(cfg.pairs.length * 2, lessThanOrEqualTo(12), reason: g.id);
    }
    expect(checked, greaterThan(0));
  });

  test('1–8 单元每单元至少 4 篇找茬短文', () {
    final ps = parseSpotItems(read('chinese-g3a-spot-items.json'));
    for (var u = 1; u <= 8; u++) {
      expect(
        ps.where((p) => p.unit == u).length,
        greaterThanOrEqualTo(4),
        reason: '第 $u 单元',
      );
    }
  });
}
