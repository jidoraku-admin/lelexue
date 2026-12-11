// MA-34：第 2 单元 2★ 应用题数据（第 1 批）与 2★ 规则声明校验。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_rules.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('第 2 单元应用题与 docs/data 同源，66 题、11 个知识点各 6 题', () {
    final asset =
        File('assets/data/math-g3-unit02-apply-items.json').readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit02-apply-items.json')
          .readAsStringSync(),
    );
    final spec = unitSpecFor(2)!;
    expect(spec.applyDataFile, 'assets/data/math-g3-unit02-apply-items.json');
    final parsed = parseUnit01Items(asset, allowedGames: spec.allowedGames);
    expect(parsed, hasLength(66));
    expect(parsed.every((i) => i.game == 'apply_choice'), isTrue);
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      expect(i['difficulty'], 2);
      expect(i['itemType'], mathLevel2ItemType);
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 11);
    expect(perKp.values.every((n) => n == 6), isTrue);
  });

  test('第 3 单元应用题与 docs/data 同源，60 题、10 个知识点各 6 题', () {
    final asset =
        File('assets/data/math-g3-unit03-apply-items.json').readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit03-apply-items.json')
          .readAsStringSync(),
    );
    final spec = unitSpecFor(3)!;
    expect(spec.applyDataFile, 'assets/data/math-g3-unit03-apply-items.json');
    final parsed = parseUnit01Items(asset, allowedGames: spec.allowedGames);
    expect(parsed, hasLength(60));
    expect(parsed.every((i) => i.game == 'apply_choice'), isTrue);
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      expect(i['difficulty'], 2);
      expect(i['itemType'], mathLevel2ItemType);
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 10);
    expect(perKp.values.every((n) => n == 6), isTrue);
  });

  test('2★ 规则声明与规则文件一致', () {
    final rules = jsonDecode(File(
                '../../services/data-platform/src/main/resources/mastery-rules/math.json')
            .readAsStringSync())['rules'] as List;
    final l2 = rules.firstWhere((r) => r['level'] == 2);
    expect(l2['itemType'], mathLevel2ItemType);
    expect(l2['threshold'], mathLevel2Rule.minAccuracy);
    expect(l2['minCount'], mathLevel2Rule.minAttempts);
    expect(mathMasteryRules, [mathLevel1Rule]);
  });
}
