import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// PH-201 第二章概念关「声音的产生与传播」数据核对（决定 0024：题目走数据文件）。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/pep/g8a/data/ch02-sound-concept.json').readAsStringSync(),
    );
  });

  test('1★ 判定：至少 5 题，每题 4 个互不相同的选项，正确下标在范围内', () {
    expect(level.id, 'ch02-sound-concept');
    expect(level.questions.length, greaterThanOrEqualTo(5));
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('判题只认正确选项', () {
    for (final q in level.questions) {
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('覆盖声的产生（振动）与传播（介质、真空不能传声）两个知识点', () {
    final all = level.questions.map((q) => '${q.prompt}${q.options.join()}').join('\n');
    expect(all, contains('振动'));
    expect(all, contains('真空'));
  });

  test('已登记在 levels.json', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch02-sound-concept'), isTrue);
  });
}
