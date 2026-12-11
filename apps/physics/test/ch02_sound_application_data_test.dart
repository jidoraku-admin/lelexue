import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第二章应用关数据（PH-203，决定 0024：题目走数据文件）。上线前不登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();

  test('第二章应用关数据：8 题，判题只认正确选项', () {
    final level = loader.parseLevel(
      File('assets/data/ch02-sound-application.json').readAsStringSync(),
    );
    expect(level.id, 'ch02-sound-application');
    expect(level.questions.length, 8);
    for (final q in level.questions) {
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('第二章应用关暂不登记 levels.json（登记见 PH-2L）', () {
    final index = loader.parseIndex(
      File('assets/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch02-sound-application'), isFalse);
  });
}
