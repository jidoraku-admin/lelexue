import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_concept_questions.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第五章概念关「透镜」数据（PH-501，决定 0024：题目走数据文件）。已于 PH-5L 登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/pep/g8a/data/ch05-lens-concept.json').readAsStringSync(),
    );
  });

  test('1★ 判定：5 题，每题 4 个互不相同选项，判题只认正确项', () {
    expect(level.id, 'ch05-lens-concept');
    expect(level.questions.length, 5);
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('数据文件与原 Dart 题目逐题一致（迁移无损）', () {
    expect(level.questions.length, ch05LensConceptQuestions.length);
    for (var i = 0; i < level.questions.length; i++) {
      final a = level.questions[i];
      final b = ch05LensConceptQuestions[i];
      expect(a.prompt, b.prompt);
      expect(a.options, b.options);
      expect(a.correctIndex, b.correctIndex);
    }
  });

  test('已登记 levels.json（PH-5L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch05-lens-concept'), isTrue);
  });
}
