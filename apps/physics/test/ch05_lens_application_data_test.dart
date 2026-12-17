import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';

// 第五章应用关「生活中的透镜」「眼睛和眼镜」数据（PH-502，决定 0024）。已于 PH-5L 登记 levels.json。
void main() {
  const loader = ChoiceLevelLoader();
  late ChoiceLevel level;

  setUpAll(() {
    level = loader.parseLevel(
      File('assets/pep/g8a/data/ch05-lens-application.json').readAsStringSync(),
    );
  });

  test('2★ 判定：不少于 5 题，每题 4 个互不相同选项，判题只认正确项', () {
    expect(level.id, 'ch05-lens-application');
    expect(level.questions.length, greaterThanOrEqualTo(5));
    for (final q in level.questions) {
      expect(q.options.length, 4, reason: q.prompt);
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex, reason: q.prompt);
      }
    }
  });

  test('已登记 levels.json（PH-5L）', () {
    final index = loader.parseIndex(
      File('assets/pep/g8a/data/levels.json').readAsStringSync(),
    );
    expect(index.any((e) => e.id == 'ch05-lens-application'), isTrue);
  });

  // PH-IN-9：按课补题，五/2、五/4 各不少于 5 题，题干不重复。
  test('按课拆分：ch05-l2、ch05-l4 各不少于 5 题', () {
    final root = jsonDecode(
            File('assets/pep/g8a/data/ch05-lens-application.json').readAsStringSync())
        as Map<String, dynamic>;
    final qs = (root['questions'] as List).cast<Map<String, dynamic>>();
    for (final l in ['ch05-l2', 'ch05-l4']) {
      expect(qs.where((q) => q['lesson'] == l).length, greaterThanOrEqualTo(5));
    }
    expect(qs.every((q) => q['lesson'] != null), isTrue);
    expect(qs.map((q) => q['prompt']).toSet().length, qs.length);
  });
}
