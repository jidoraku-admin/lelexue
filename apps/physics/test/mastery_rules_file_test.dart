import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/mastery/mastery_rules.dart';
import 'package:lelexue_physics/mastery/mastery_settlement.dart';

// PH-106-c：结算星级判定与 mastery-rules/physics.json、第一章数据保持一致。
void main() {
  final file = jsonDecode(File('mastery-rules/physics.json').readAsStringSync())
      as Map<String, dynamic>;
  final rule1 = (file['rules'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((r) => r['level'] == 1);

  test('physics.json 的 1★ 门槛与代码声明一致', () {
    final decl = physicsMasteryRules.firstWhere((r) => r.level == 1);
    expect(file['subject'], 'physics');
    expect((rule1['threshold'] as num).toDouble(), decl.minAccuracy);
    expect(rule1['minCount'], decl.minAttempts);
  });

  test('按 physics.json 门槛：恰好达标得 1★，差一题不得', () {
    final n = rule1['minCount'] as int;
    final t = (rule1['threshold'] as num).toDouble();
    final correct = (n * t).ceil();
    List<bool> mk(int c) => [for (var i = 0; i < n; i++) i < c];
    expect(starsEarned(kind: MasteryKind.recognition, results: mk(correct)), 1);
    expect(
        starsEarned(kind: MasteryKind.recognition, results: mk(correct - 1)), 0);
    expect(
        starsEarned(
            kind: MasteryKind.recognition, results: mk(n).sublist(0, n - 1)),
        0,
        reason: '题数不足 minCount 不得星');
  });

  test('第一章 P1 数据题数足够达到 1★ 门槛，且题目 level 为 1', () {
    final bank =
        jsonDecode(File('assets/pep/g8a/data/ch01-p1-ruler.json').readAsStringSync())
            as Map<String, dynamic>;
    final items = (bank['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, greaterThanOrEqualTo(rule1['minCount'] as int));
    expect(items.every((i) => i['level'] == 1), isTrue);
    final allRight = List<bool>.filled(items.length, true);
    expect(starsEarned(kind: MasteryKind.recognition, results: allRight), 1);
  });
}
