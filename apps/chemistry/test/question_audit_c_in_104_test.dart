// C-IN-104：题目核对「确认错」先修项防回归（依据 resolution-chemistry-u1-3.md）。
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
}
