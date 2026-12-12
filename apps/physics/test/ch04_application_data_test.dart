import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第四章应用关「镜子迷宫」数据（PH-406，决定 0024）。已登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/data/ch04-application.json').readAsStringSync(),
    );
  });

  test('2★ 判定：5 题，每题 4 个互不相同选项，判题只认正确项', () {
    expect(level.id, 'ch04-application');
    expect(level.questions.length, 5);
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('已登记 levels.json（PH-406）', () {
    final index = loader.parseIndex(
      File('assets/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch04-application'), isTrue);
  });
}
