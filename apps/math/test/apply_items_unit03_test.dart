// MA-34 第 2 批：第 3 单元 2★ 应用题数据校验。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_rules.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('第 3 单元应用题与 docs/data 同源，74 题、13 个知识点（k008 为 8 题，k012、k013 各 3 题，其余各 6 题）', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit03-apply-items.json')
        .readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit03-apply-items.json')
          .readAsStringSync(),
    );
    final spec = unitSpecFor(3)!;
    expect(spec.applyDataFile, 'assets/pep/g3a/data/math-g3-unit03-apply-items.json');
    expect(spec.allowedGames, contains('apply_choice'));
    final parsed = parseUnit01Items(asset, allowedGames: spec.allowedGames);
    expect(parsed, hasLength(74));
    expect(parsed.every((i) => i.game == 'apply_choice'), isTrue);
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    final ids = <String>{};
    for (final i in json['items'] as List) {
      expect(i['difficulty'], 2);
      expect(i['itemType'], mathLevel2ItemType);
      expect(ids.add(i['id'] as String), isTrue);
      final opts = i['options'] as List;
      expect(opts, hasLength(3));
      expect(opts.map((o) => o['text']).toSet(), hasLength(3));
      final idx = (i['answer'] as Map)['index'] as int;
      expect(idx, inInclusiveRange(0, 2));
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 13);
    for (final e in perKp.entries) {
      expect(e.value,
          e.key.endsWith('k008') ? 8 : (e.key.endsWith('k012') || e.key.endsWith('k013')) ? 3 : 6);
    }
  });
}
