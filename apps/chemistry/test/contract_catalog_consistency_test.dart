// 契约 catalog.json（S-54-a 1.4）与化学自己的目录 chemistry_catalog.json、单元清单必须一致，
// 防止加了课却忘了更新契约目录（hub 与契约检查脚本读的是契约目录）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';

void main() {
  test('catalog.json 的单元与课和 chemistry_catalog.json 一一对应', () {
    final eds = ChemistryEditions.parse(
      File('assets/editions.json').readAsStringSync(),
    );
    for (final v in eds.volumes) {
      final contract = jsonDecode(
        File('assets/${v.catalog}').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(contract['edition'], v.edition);
      expect(contract['volume'], v.volume);
      final own = jsonDecode(
        File('assets/${v.edition}/${v.volume}/data/chemistry_catalog.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(own['idPrefix'], v.idPrefix, reason: 'editions.json 的 idPrefix');
      final ownIds = [
        for (final l in own['lessons'] as List) l['id'] as String,
      ];
      final contractRefs = [
        for (final u in contract['units'] as List)
          for (final l in u['lessons'] as List) l['ref'] as String,
      ];
      expect(contractRefs, ownIds);
    }
  });
}
