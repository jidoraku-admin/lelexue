import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-e：物理第一章真实题库（PH-110-b/c，apps/physics/assets/pep/g8a/data/ch01-*.json）
/// 过审核流水线的自动校验步（review-physics-execution.md 第 2 节）。
const registry = <String, String>{
  'physics.choice': 'choice',
  'physics.ruler_read': 'text',
  'physics.speed_value': 'text',
  'physics.motion_classify': 'choice',
};

const files = [
  'ch01-p1-ruler.json',
  'ch01-p2-speed.json',
  'ch01-p3-uniform.json',
  'ch01-p4-frame.json',
  'ch01-boss.json',
  'ch01-review.json',
];

List<Map<String, dynamic>> load(String name) {
  final f = File('../../apps/physics/assets/pep/g8a/data/$name');
  final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  return [for (final x in j['items'] as List) x as Map<String, dynamic>];
}

void main() {
  for (final name in files) {
    test('$name 每题通过单题校验', () {
      final items = load(name);
      expect(items, isNotEmpty);
      for (final q in items) {
        expect(validateQuestion(q, registry: registry), isEmpty,
            reason: '${q['id']}');
      }
    });
  }

  test('第一章整批唯一性（V12）', () {
    final batch = [for (final n in files) ...load(n)];
    expect(batch.length, greaterThanOrEqualTo(40));
    expect(validateUniqueness(batch), isEmpty);
  });
}
