import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';

Level _level(Stage stage, {String id = 'p1'}) => Level(
  id: id,
  stage: stage,
  title: '练习',
  passRate: 0.6,
  questions: [
    for (var i = 0; i < 5; i++)
      Question(
        id: 'q$i',
        prompt: 'hello$i',
        options: const ['你好', '再见'],
        answer: 0,
        explanation: '提示$i',
        knowledgePointId: 'kp1',
      ),
  ],
);

// 知识点 kp1 已达 2★ → 拥有技能卡。
Progress _owner() => Progress(mastered: ['kp1#2']);

Widget _page(Level level, Progress p) => MaterialApp(
  home: LevelPage(
    level: level,
    progress: p,
    store: const ProgressStore(unitCode: 'Unit 1'),
  ),
);

void main() {
  test('用卡的题目不计 2★/3★，但仍计通过线', () {
    final run = LevelRun(_level(Stage.word));
    for (var i = 0; i < 5; i++) {
      if (i == 0) run.useSkillCard();
      run.answer(0);
      run.next();
    }
    expect(run.passed, isTrue);
    expect(run.percent, 100);
    expect(run.stars, 2); // 扣除用卡题后 4/5 = 80%
  });

  test('已答对或已用过时再用卡无效', () {
    final run = LevelRun(_level(Stage.word));
    expect(run.useSkillCard(), isTrue);
    expect(run.useSkillCard(), isFalse);
    run.answer(0);
    run.next();
    expect(run.cardUsedOnCurrent, isFalse);
  });

  testWidgets('拥有技能卡时练习关可用，点后显示提示', (t) async {
    await t.pumpWidget(_page(_level(Stage.word), _owner()));
    expect(find.byKey(const ValueKey('use-skill-card')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('use-skill-card')));
    await t.pump();
    expect(find.byKey(const ValueKey('skill-card-hint')), findsOneWidget);
    expect(find.byKey(const ValueKey('use-skill-card')), findsNothing);
  });

  testWidgets('没有技能卡时不显示按钮', (t) async {
    await t.pumpWidget(_page(_level(Stage.word), Progress()));
    expect(find.byKey(const ValueKey('use-skill-card')), findsNothing);
  });

  testWidgets('Boss 战不可用技能卡', (t) async {
    await t.pumpWidget(_page(_level(Stage.boss, id: 'boss'), _owner()));
    expect(find.byKey(const ValueKey('use-skill-card')), findsNothing);
  });
}
