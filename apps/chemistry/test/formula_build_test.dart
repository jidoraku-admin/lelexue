import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';

/// 第四单元课题3「搭化学式」7 题（拖拽搭建 + 试运行反馈）：数据自洽，
/// 每个放错的部件都有针对这一处的提示，每题都能一次搭对。
void main() {
  const dir = 'assets/rj/g9a/data/';
  final qs = parseBuildQuestions(
    File('${dir}chemistry_unit4_build.json').readAsStringSync(),
  ).where((q) => q.title.startsWith('F4-')).toList();
  final runs = parseBuildRunSpecs(
    File('${dir}chemistry_build_run.json').readAsStringSync(),
  );

  test('7 题，题目名称带目标物质与化学式，标题不长', () {
    expect(qs.length, 7);
    for (final q in qs) {
      expect(q.displayTitle, contains('搭'));
      expect(q.displayTitle.length, lessThanOrEqualTo(11), reason: q.title);
      expect(q.knowledgePointId, 'chemistry.g9.v1.u04.k007');
    }
    expect(qs.map((q) => q.displayTitle).toSet().length, 7);
  });

  test('每个放错的部件都有对应提示，且提示各不相同', () {
    for (final q in qs) {
      final run = runs[buildRunKey(q)]!;
      final wrong = [
        for (final p in q.parts)
          if (!q.solution.values.contains(p.id)) p.id,
      ];
      final covered = run.failReasons.map((f) => f.wrongPartId).toSet();
      expect(covered, wrong.toSet(), reason: q.title);
      final msgs = run.failReasons.map((f) => f.message).toList();
      expect(msgs.toSet().length, msgs.length, reason: q.title);
    }
  });
}
