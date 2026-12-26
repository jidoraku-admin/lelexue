import 'package:shared/widgets/widgets.dart';

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/progress_repository.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

/// 预置进度：第 1～7 单元题目里出现的知识点全部达到 1★ 和 2★，
/// 所有单元和星级题组都已开放。供直接测试后面单元入口的用例使用（全面自评 2026-12-13 起入口按单元顺序开放）。
Future<ProgressStorage> unlockedStorage(UserId userId) async {
  // 上一个用例没读完的资源会留在 rootBundle 的缓存里，本用例再读会一直等，先清掉。
  rootBundle.clear();
  final scoring = ChemistryScoring(userId: userId);
  final points = <String>{};
  for (var n = 1; n <= 7; n++) {
    final f = File('assets/rj/g9a/data/chemistry_unit${n}_questions.json');
    if (!f.existsSync()) continue;
    final root = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final set in root['sets'] as List) {
      for (final q in (set as Map<String, dynamic>)['questions'] as List) {
        points.add((q as Map<String, dynamic>)['knowledgePointId'] as String);
      }
    }
  }
  // 按课补题里的知识点（如第二单元课题 1 的空气组成）也要达到 1★、2★。
  final lq = File('assets/rj/g9a/data/chemistry_lesson_questions.json');
  if (lq.existsSync()) {
    final root = jsonDecode(lq.readAsStringSync()) as Map<String, dynamic>;
    for (final q in root['questions'] as List) {
      points.add((q as Map<String, dynamic>)['knowledgePointId'] as String);
    }
  }
  final at = DateTime.utc(2026, 12, 1);
  for (final kp in points) {
    for (final level in [1, 2]) {
      for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
        scoring.recordAnswer(
          knowledgePointId: kp,
          level: level,
          correct: true,
          answeredAt: at,
          questionId: '$kp-$level-$i',
        );
      }
    }
  }
  scoring.drainPendingMastery();
  final storage = InMemoryProgressStorage();
  await ChemistryProgressRepository(
    storage: storage,
    userId: userId,
  ).save(scoring);
  // 先学后练（C-IN-12）：已有学习数据的课视为学过，直接测练习入口的用例不被学习门拦住。
  final learn = LearnProgress(storage: storage, userId: userId);
  for (final lesson in chemistryLessons) {
    await learn.markLearned(lesson.id);
  }
  return storage;
}

/// 入口是可滚动列表，后面单元的按钮要滚到可见才会构建。
Future<void> scrollToEntry(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// 等入口的数据读完（真实异步），再把 [finder] 滚到可见。
Future<void> findInEntry(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 60; i++) {
    if (find.byType(Scrollable).evaluate().isNotEmpty &&
        find.byType(LxSkeleton).evaluate().isEmpty) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  // C-IN-120 ③：入口多的课把后面的入口折进「更多练习」；沿途遇到就展开，再继续找。
  final scrollable = find.byType(Scrollable).first;
  for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
    final more = find.textContaining('更多练习');
    if (more.evaluate().isNotEmpty) {
      await tester.tap(more.first, warnIfMissed: false);
      await tester.pumpAndSettle();
      if (finder.evaluate().isNotEmpty) break;
    }
    await tester.drag(scrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}
