import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/u1_drop_select_page.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_level2_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';

void main() {
  setUpAll(installGuideFixture);
  final u1DropQuestions = parseU1DropQuestions(
    File(u1DropAssetPath).readAsStringSync(),
  );
  final raw = File(u1DropLevel2AssetPath).readAsStringSync();
  final questions = parseU1DropLevel2(raw);

  test('下落选择 2★ 数据文件解析通过，题数不少于最少作答数', () {
    expect(
      questions.length,
      greaterThanOrEqualTo(ChemistryScoring.minAttempts),
    );
  });

  test('下落选择 2★ 题目结构合法：固定两个选项，知识点 k001，2★', () {
    for (final q in questions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k001', reason: q.id);
      expect(q.level, 2, reason: q.id);
      expect(q.options, u1DropOptions, reason: q.id);
      expect(
        q.answerIndex == u1DropChemicalIndex ||
            q.answerIndex == u1DropPhysicalIndex,
        isTrue,
        reason: q.id,
      );
      expect(q.explanation.trim(), isNotEmpty, reason: q.id);
      expect(q.prompt.trim(), isNotEmpty, reason: q.id);
    }
  });

  test('下落选择 2★ 答案两类都出现', () {
    final chem = questions
        .where((q) => q.answerIndex == u1DropChemicalIndex)
        .length;
    final phys = questions
        .where((q) => q.answerIndex == u1DropPhysicalIndex)
        .length;
    expect(chem, greaterThanOrEqualTo(2));
    expect(phys, greaterThanOrEqualTo(2));
  });

  test('下落选择 2★ 题目 id 与其他 U1 题目均不重复', () {
    final unit1 = parseUnit1Questions(
      File(unit1QuestionsAssetPath).readAsStringSync(),
    );
    final ids = [
      ...u1DropQuestions,
      ...questions,
      for (final set in unit1.sets.values) ...set,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  testWidgets('2★ 答错：给出原理解释与「有无新物质」点评，不扣分', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: questions),
      ),
    );
    final first = questions.first;
    final wrongKey = first.answerIndex == u1DropChemicalIndex
        ? const Key('bin-physical')
        : const Key('bin-chemical');
    await tester.tap(find.byKey(wrongKey));
    await tester.pump();

    expect(find.text(first.explanation), findsOneWidget);
    expect(find.text('向导：$guideLevel2WrongLine'), findsOneWidget);
    expect(guideLevel2WrongLine, contains('不扣分'));
    expect(guideLevel2WrongLine, contains('新物质'));
  });

  test('2★ 每题解释都点明判断依据（新物质）', () {
    for (final q in questions) {
      expect(q.explanation, contains('新物质'), reason: q.id);
    }
  });

  testWidgets('2★ 验收：全部答对，达到 2★ 掌握门槛且只记一次', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: questions),
      ),
    );
    for (final q in questions) {
      await tester.tap(
        find.byKey(
          q.answerIndex == u1DropChemicalIndex
              ? const Key('bin-chemical')
              : const Key('bin-physical'),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(LxButton).last);
      await tester.pump();
    }
    expect(scoring.isMastered('chemistry.g9.v1.u01.k001', 2), isTrue);
    expect(find.textContaining('掌握草稿'), findsNothing);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    // 决定 0094 补充：2★ 结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/u1_drop_level2_settlement.png'),
    );
  });

  test('解析拒绝非法答案字段', () {
    expect(
      () => parseU1DropLevel2(
        '{"knowledgePointId":"chemistry.g9.v1.u01.k001","level":2,'
        '"questions":[{"id":"x","prompt":"p","answer":"maybe","explanation":"e"}]}',
      ),
      throwsFormatException,
    );
  });
}
