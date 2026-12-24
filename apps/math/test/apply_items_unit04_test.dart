// MA-34 第 3 批：第 4 单元 2★ 应用题数据校验。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_rules.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('第 4 单元应用题与 docs/data 同源，78 题、12 个知识点（k009 8 题、k012 10 题，其余各 6 题）', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit04-apply-items.json')
        .readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit04-apply-items.json')
          .readAsStringSync(),
    );
    final spec = unitSpecFor(4)!;
    expect(
      spec.applyDataFile,
      'assets/pep/g3a/data/math-g3-unit04-apply-items.json',
    );
    expect(spec.allowedGames, contains('apply_choice'));
    final parsed = parseUnit01Items(asset, allowedGames: spec.allowedGames);
    expect(parsed, hasLength(78));
    expect(parsed.where((i) => i.game == 'apply_choice'), hasLength(76));
    expect(parsed.where((i) => i.game == 'apply_fill'), hasLength(2));
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    final ids = <String>{};
    for (final i in json['items'] as List) {
      expect(i['difficulty'], 2);
      expect(ids.add(i['id'] as String), isTrue);
      if (i['itemType'] == 'math.apply_fill') {
        expect(i.containsKey('options'), isFalse); // MA-94：真填空，无选项
        final kp = (i['knowledgePoints'] as List).single as String;
        perKp[kp] = (perKp[kp] ?? 0) + 1;
        continue;
      }
      expect(i['itemType'], mathLevel2ItemType);
      final opts = i['options'] as List;
      expect(opts, hasLength(3));
      expect(opts.map((o) => o['text']).toSet(), hasLength(3));
      final idx = (i['answer'] as Map)['index'] as int;
      expect(idx, inInclusiveRange(0, 2));
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 12);
    for (final e in perKp.entries) {
      expect(
        e.value,
        e.key.endsWith('k009')
            ? 8
            : e.key.endsWith('k012')
            ? 10
            : 6,
      );
    }
  });
}
