import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-29-b：数学第 2 单元（MA-17，只导数据，不改 apps/math/lib）
/// 共通侧核对：数据文件过 question-model 单题校验与整批唯一性。
const registry = <String, String>{
  'math.observe_choice': 'choice',
  'math.match_viewpoint': 'choice',
};

List<Map<String, dynamic>> load(String name) {
  final f = File('../../apps/math/assets/pep/g3a/data/$name');
  final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  return [for (final x in j['items'] as List) x as Map<String, dynamic>];
}

void main() {
  final items = load('math-g3-unit02-items.json');

  test('第 2 单元不少于 66 题，id 与单元号属 u02', () {
    expect(items.length, greaterThanOrEqualTo(66));
    for (final q in items) {
      expect(q['unit'], 'u02');
      expect((q['id'] as String).startsWith('math.g3.v1.u02.i'), isTrue);
    }
  });

  test('每题通过单题校验', () {
    for (final q in items) {
      expect(validateQuestion(q, registry: registry), isEmpty,
          reason: '${q['id']}');
    }
  });

  test('整批唯一性（V12）', () {
    expect(validateUniqueness(items), isEmpty);
  });
}
