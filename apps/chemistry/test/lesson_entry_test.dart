import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-7：入口按 单元 → 课 → 该课掌握步骤 展示，且从 buildSubjectEntry 可达。
final Map<String, ProgressStorage> _storage = {};

void main() {
  test('课表：28 课，id 唯一，知识点不重复归属', () {
    expect(chemistryLessons.length, 28);
    expect({for (final l in chemistryLessons) l.id}.length, 28);
    // 实践活动课没有自己的知识点，points 借用所练课的细点（C-IN-316），只查正课不重复归属。
    final points = [
      for (final l in chemistryLessons.where((l) => l.kind == LessonKind.lesson))
        ...l.points,
    ];
    expect(points.toSet().length, points.length);
    expect(
      chemistryLessons.where((l) => l.kind == LessonKind.lesson).length,
      18,
    );
    expect(lessonsOfUnit(3).map((l) => l.id), [
      'u03.l1',
      'u03.l2',
      'u03.l3',
      'u03.x2',
    ]);
  });

  test('目录 coversLevels：操作玩法覆盖的知识点与星级', () {
    final l1 = lessonsOfUnit(4).firstWhere((l) => l.id == 'u04.l1');
    expect(l1.coversPlay('chemistry.g9.v1.u04.k003', 2), isTrue);
    expect(l1.coversPlay('chemistry.g9.v1.u04.k003', 3), isTrue);
    // C-IN-316：细分后 k003 的 1★ 也有操作玩法；k010 仍没有玩法覆盖。
    expect(l1.coversPlay('chemistry.g9.v1.u04.k003', 1), isTrue);
    expect(l1.coversPlay('chemistry.g9.v1.u04.k010', 1), isFalse);
    expect(l1.coversPlay('chemistry.g9.v1.u04.k001', 2), isFalse);
    expect(
      lessonsOfUnit(1).first.coversPlay('chemistry.g9.v1.u01.k001', 1),
      isFalse,
    );
  });

  test('课题3 有三个分类篮入口，题目存在且知识点与目录一致', () {
    final l3 = lessonsOfUnit(4).firstWhere((l) => l.id == 'u04.l3');
    final baskets = l3.entries.where((e) => e.kind == 'basket').toList();
    expect(baskets.length, 3);
    final qs = {
      for (final q in parseBasketQuestions(
        File('assets/rj/g9a/data/chemistry_basket.json').readAsStringSync(),
      ))
        q.id: q,
    };
    final kps = <String>{};
    for (final e in baskets) {
      final q = qs[e.page];
      expect(q, isNotNull, reason: '${e.page} 不在分类篮数据里');
      expect(l3.ownsPoint(q!.knowledgePointId), isTrue);
      kps.add(q.knowledgePointId);
      expect(l3.coversPlay(q.knowledgePointId, q.level), isTrue);
    }
    expect(kps.length, 3, reason: '每个知识点各有一个分类篮');
  });

  test('课题1 有两个分类篮入口（净化步骤、吸附与蒸馏），声明覆盖 1★', () {
    final l1 = lessonsOfUnit(4).firstWhere((l) => l.id == 'u04.l1');
    final baskets = l1.entries.where((e) => e.kind == 'basket').toList();
    expect(baskets.length, 2);
    final qs = {
      for (final q in parseBasketQuestions(
        File('assets/rj/g9a/data/chemistry_basket.json').readAsStringSync(),
      ))
        q.id: q,
    };
    for (final e in baskets) {
      final q = qs[e.page];
      expect(q, isNotNull, reason: '${e.page} 不在分类篮数据里');
      expect(l1.ownsPoint(q!.knowledgePointId), isTrue);
      expect(l1.coversPlay(q.knowledgePointId, q.level), isTrue);
    }
  });

  test('逐课解锁：下一课在上一课 1★ 达标后开放', () {
    final l1 = lessonsOfUnit(1)[0];
    final l2 = lessonsOfUnit(1)[1];
    final kp = 'chemistry.g9.v1.${l1.points.first}';
    final qs = [
      Question(
        id: 'q1',
        knowledgePointId: kp,
        level: 1,
        prompt: 'p',
        options: const ['a', 'b'],
        answerIndex: 0,
        explanation: 'e',
      ),
    ];
    final s = ChemistryScoring(userId: UserId('u-lock'));
    expect(lessonUnlocked(l1, qs, s), isTrue);
    expect(lessonUnlocked(l2, qs, s), isFalse);
    expect(lessonUnlocked(l2, qs, s, unlockAll: true), isTrue);
    for (var i = 0; i < 5; i++) {
      s.recordAnswer(
        knowledgePointId: kp,
        level: 1,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 14),
        newContext: false,
      );
    }
    expect(lessonUnlocked(l2, qs, s), isTrue);
    // 上一课没有 1★ 题时不设门槛。
    expect(
      lessonUnlocked(l2, const [], ChemistryScoring(userId: UserId('x'))),
      isTrue,
    );
  });

  testWidgets('入口列出各课，课下是该课的掌握步骤与星级', (tester) async {
    _storage['u-lesson-1'] = await unlockedStorage(UserId('u-lesson-1'));
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-lesson-1'),
          storage: _storage['u-lesson-1'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    for (final id in ['u01.l1', 'u02.a1', 'u03.l2', 'u03.x2', 'u07.x6']) {
      await findInEntry(tester, find.byKey(Key('chem-lesson-$id')));
      expect(find.byKey(Key('chem-lesson-$id')), findsOneWidget, reason: id);
    }
    // 实践活动2 已有「原子模型检验」操作游戏，不再是空课，也不显示星级。
    expect(find.byKey(const Key('chem-lesson-u03.x2-empty')), findsNothing);
    expect(find.byKey(const Key('chem-lesson-u03.x2-stars')), findsNothing);
    // 实验活动1、实践活动6 已挂上玩法或知识点，不再是空课。
    expect(find.byKey(const Key('chem-lesson-u02.a1-empty')), findsNothing);
    expect(find.byKey(const Key('chem-lesson-u07.x6-empty')), findsNothing);
    // 预置进度已达 2★：第一单元课题1 至少 2★。
    await findInEntry(
      tester,
      find.byKey(const Key('chem-lesson-u01.l1-stars')),
    );
    final stars = tester.widget<Text>(
      find.byKey(const Key('chem-lesson-u01.l1-stars')),
    );
    expect(stars.data, startsWith('★★'));
  });
}
