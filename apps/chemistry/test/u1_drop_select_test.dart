import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'unit1_fixture.dart';

import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/u1_drop_select_page.dart';
import 'package:shared/core/core.dart';

final _unit1 = loadUnit1Fixture();
final u1DropQuestions = loadU1DropFixture();

void main() {
  setUpAll(installGuideFixture);
  test('下落选择题目结构合法：两个固定选项，知识点 k001，1★', () {
    expect(
      u1DropQuestions.length,
      greaterThanOrEqualTo(ChemistryScoring.minAttempts),
    );
    for (final q in u1DropQuestions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k001');
      expect(q.level, 1);
      expect(q.options, u1DropOptions);
      expect(
        q.answerIndex == u1DropChemicalIndex ||
            q.answerIndex == u1DropPhysicalIndex,
        isTrue,
      );
      expect(q.explanation.trim(), isNotEmpty);
      expect(q.prompt.trim(), isNotEmpty);
    }
  });

  test('下落选择 1★ 数据文件解析拒绝非法答案字段', () {
    expect(
      () => parseU1DropQuestions(
        '{"knowledgePointId":"chemistry.g9.v1.u01.k001","level":1,'
        '"questions":[{"id":"x","prompt":"p","answer":"maybe","explanation":"e"}]}',
      ),
      throwsFormatException,
    );
  });

  test('下落选择答案两类都出现，避免全部为同一答案', () {
    final chem = u1DropQuestions
        .where((q) => q.answerIndex == u1DropChemicalIndex)
        .length;
    final phys = u1DropQuestions
        .where((q) => q.answerIndex == u1DropPhysicalIndex)
        .length;
    expect(chem, greaterThanOrEqualTo(2));
    expect(phys, greaterThanOrEqualTo(2));
  });

  test('下落选择题目 id 唯一，且与 U1 选择题 id 不冲突', () {
    final ids = [
      ...u1DropQuestions,
      ..._unit1.of(unit1SetU1aL1),
      ..._unit1.of(unit1SetU1bL1),
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  testWidgets('下落选择：页面固定显示向导安全提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );
    expect(find.byKey(const Key('guide-safety')), findsOneWidget);
    expect(find.textContaining('不直视强光，手不靠近热源'), findsOneWidget);
  });

  testWidgets('下落选择：选对后显示答对与解释，选项不可再点', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );

    final first = u1DropQuestions.first;
    expect(find.text(first.prompt), findsOneWidget);
    await tester.tap(find.byKey(const Key('bin-chemical')));
    await tester.pump();

    expect(find.text('答对了。'), findsOneWidget);
    expect(find.text(first.explanation), findsOneWidget);
    expect(find.byKey(const Key('guide-wrong')), findsNothing);

    final btn = tester.widget<LxButton>(find.byKey(const Key('bin-physical')));
    expect(btn.onPressed, isNull);
  });

  testWidgets('下落选择：选错后显示正确答案与向导提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );

    final first = u1DropQuestions.first; // 化学变化
    expect(first.answerIndex, u1DropChemicalIndex);
    await tester.tap(find.byKey(const Key('bin-physical')));
    await tester.pump();

    expect(
      find.textContaining('正确答案是：${u1DropOptions[u1DropChemicalIndex]}'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
  });

  testWidgets('下落选择：全部答对后显示结果并记录 1★ 掌握草稿', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );

    for (final q in u1DropQuestions) {
      expect(find.text(q.prompt), findsOneWidget);
      final key = q.answerIndex == u1DropChemicalIndex
          ? const Key('bin-chemical')
          : const Key('bin-physical');
      await tester.tap(find.byKey(key));
      await tester.pump();
      await tester.tap(find.text(q == u1DropQuestions.last ? '查看结果' : '下一题'));
      await tester.pump();
    }

    expect(
      find.text('一次答对 ${u1DropQuestions.length} / ${u1DropQuestions.length} 题'),
      findsOneWidget,
    );
    final drafts = scoring.drainPendingMastery();
    expect(drafts, isNotEmpty);
    expect(drafts.every((d) => d.level == 1), isTrue);
    // 决定 0094 补充：结算页 golden 图，证明乐乐、星级、学到了什么、返回已渲染。
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('回到课程'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/u1_drop_select_settlement.png'),
    );
  });

  testWidgets('下落选择：卡片随时间真的下落，落地没投算答错并扣一格', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(
          scoring: scoring,
          questions: u1DropQuestions,
          fallSeconds: 4,
        ),
      ),
    );
    final y0 = tester.getTopLeft(find.byType(LxCard)).dy;
    await tester.pump(const Duration(seconds: 2));
    final y1 = tester.getTopLeft(find.byType(LxCard)).dy;
    expect(y1, greaterThan(y0));
    expect(find.textContaining('■■■'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('卡片落地了，掉进地里，扣一格'), findsOneWidget);
    expect(find.textContaining('■■□'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('下落选择：投错掉进地里扣一格，答对不扣', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );
    await tester.tap(find.byKey(const Key('bin-physical'))); // 第一题答案是化学变化
    await tester.pump();
    expect(find.textContaining('■■□'), findsOneWidget);
  });
}
