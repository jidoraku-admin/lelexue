// C-IN-104：题目核对「确认错」先修项防回归（依据 resolution-chemistry-u1-3.md）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const dir = 'assets/rj/g9a/data/';
  String read(String f) => File('$dir$f').readAsStringSync();

  test('空气成分：二氧化碳不再写 0.03%（教材 0.04%）', () {
    for (final f in [
      'chemistry_more_build.json',
      'chemistry_pour_sort.json',
      'chemistry_lesson_questions.json',
    ]) {
      expect(read(f).contains('0.03%'), isFalse, reason: f);
    }
  });

  test('u2-l2-q15/q16：木条伸入瓶中，不写放在瓶口/验满', () {
    final s = read('chemistry_unit2_questions.json');
    expect(s.contains('放在集气瓶口附近'), isFalse);
    expect(s.contains('放在瓶口'), isFalse);
    expect(s.contains('确认氧气已收集满'), isFalse);
    expect(s.contains('伸入集气瓶中，观察是否复燃'), isTrue);
  });

  test('第二单元倒水分类：不含向上排空气法/验满/氯酸钾/长颈漏斗（E3–E7、E9）', () {
    final s = read('chemistry_pour_sort.json');
    final start = s.indexOf('"id": "ps-u02-k001"');
    final end = s.indexOf('"id": "ps-u02-k008"');
    expect(start >= 0 && end > start, isTrue);
    final seg = s.substring(start, end);
    for (final w in ['向上排空气法', '验满', '氯酸钾', '长颈漏斗', '大气泡']) {
      expect(seg.contains(w), isFalse, reason: w);
    }
    final k3b = s.substring(s.indexOf('"id": "ps-u02-k003-b"'));
    final line = k3b.substring(0, k3b.indexOf('\n'));
    for (final w in ['向上排空气法', '验满', '大气泡']) {
      expect(line.contains(w), isFalse, reason: 'k003-b $w');
    }
  });

  test('T1：试管夹夹持位置按教材 P19（距管口 1/4～1/3 处），不写靠近试管口', () {
    for (final f in [
      'recipes.json',
      'chemistry_step_flow.json',
      'chemistry_more_sort.json',
      'chemistry_lab_bench.json',
      'chemistry_unit1_questions.json',
    ]) {
      final s = read(f);
      expect(s.contains('靠近试管口'), isFalse, reason: f);
      expect(s.contains('近口处'), isFalse, reason: f);
    }
    expect(read('recipes.json').contains('四分之一到三分之一处'), isTrue);
  });

  test('T14：实验 3-1 统一写「少量品红」，不写一小块/一滴', () {
    for (final f in [
      'chemistry_unit3_experiments.json',
      'chemistry_phenomena.json',
      'chemistry_lesson_questions.json',
      '../learn/unit03.json',
      '../learn/explain_scripts.json',
    ]) {
      final s = read(f);
      expect(s.contains('一小块品红'), isFalse, reason: f);
      expect(s.contains('一滴品红'), isFalse, reason: f);
    }
  });

  test('T18：ps-u03-k001 不含金刚石、氯化镁，且仍不少于 5 项', () {
    final j = jsonDecode(read('chemistry_pour_sort.json'));
    Map<String, dynamic>? found;
    void walk(dynamic o) {
      if (o is Map<String, dynamic>) {
        if (o['id'] == 'ps-u03-k001') found = o;
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }
    walk(j);
    expect(found, isNotNull);
    final txt = jsonEncode(found);
    expect(txt.contains('金刚石'), isFalse);
    expect(txt.contains('氯化镁'), isFalse);
    expect((found!['items'] as List).length, greaterThanOrEqualTo(5));
  });
}
