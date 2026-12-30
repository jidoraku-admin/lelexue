import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// PH-112-b：第一章应用关数据（决定 0024：题目走数据文件）。
void main() {
  const loader = ChoiceLevelLoader();

  test('应用关数据：6 题（设计 6.4.2 节），判题只认正确选项', () {
    final level = loader.parseLevel(
      File('assets/pep/g8a/data/ch01_application.json').readAsStringSync(),
    );
    expect(level.id, 'ch01-application');
    expect(level.questions.length, 69); // PH-IN-195：54 题；PH-IN-201 补 1.1.10、1.1.11、1.3.10 共 10 题（#55–#64）；补 1.2.1、1.3.7、1.3.8、1.4.4 共 5 题（#65–#69）
    for (final q in level.questions) {
      expect(q.options.length, inInclusiveRange(3, 4), reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('第 3 题平均速度 = 1800 / 300 = 6 m/s', () {
    final level = loader.parseLevel(
      File('assets/pep/g8a/data/ch01_application.json').readAsStringSync(),
    );
    final q = level.questions[7 + 2]; // 前 7 题为第 1 课（PH-IN-49）
    expect(q.options[q.correctIndex], '${1800 / 300} m/s'.replaceAll('.0', ''));
  });

  test('应用关已登记在 levels.json，且为第一项', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.first.id, 'ch01-application');
  });
}
