// S-66-d：五科结算页在 390 与 1280 宽的组件测试（含 golden 截图，放 test/goldens/）。
// 数学、化学、物理渲染各科真实结算页；英语、语文的结算页依赖各自包内资源，
// 这里用与其页面一致的 ResultScaffold 参数渲染（真实页面流程见各科 smoke 测试）。
// 更新截图：flutter test --update-goldens test/result_pages_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/chemistry_result.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/lamp/lamp_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart' show UiTokens;
import 'package:shared/widgets/widgets.dart'
    show LxStars, ResultScaffold, SettlementPanel;

const _widths = [390.0, 1280.0];

void _size(WidgetTester t, double w) {
  t.view.physicalSize = Size(w, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _mount(WidgetTester t, Widget home) => t.pumpWidget(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: UiTokens.theme(),
    home: Scaffold(body: home),
  ),
);

Future<void> _check(
  WidgetTester t,
  String subject,
  double w, {
  required String reward,
  required String primary,
  bool unified = false,
}) async {
  expect(t.takeException(), isNull);
  // 化学已换共通统一结算页（SettlementPanel），其余仍是 ResultScaffold。
  expect(
    find.byType(unified ? SettlementPanel : ResultScaffold),
    findsOneWidget,
  );
  expect(find.byType(LxStars), findsOneWidget, reason: '星级');
  expect(find.textContaining(reward), findsWidgets, reason: '奖励标签');
  expect(find.text(primary), findsOneWidget, reason: '再来一次');
  if (!unified) {
    expect(find.text('看看成长'), findsOneWidget, reason: '回到学习/成长');
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/result_${subject}_${w.toInt()}.png'),
  );
}

void main() {
  setUpAll(() async {
    // 数学目录数据在 apps/math 下，从 hub 目录按相对路径读同一份。
    await loadMathCatalog((path) async => File('../math/$path').readAsString());
  });

  for (final w in _widths) {
    testWidgets('数学结算页 $w', (t) async {
      _size(t, w);
      await _mount(
        t,
        Unit01Page(
          showConcepts: false,
          items: [
            for (var i = 1; i <= 2; i++)
              Unit01Item(
                id: 'math.g3.v1.u01.k00$i',
                game: 'other_game',
                prompt: '第$i题',
                answer: '对',
                distractors: const ['错'],
              ),
          ],
        ),
      );
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(const Key('option-对')));
        await t.pump();
        await t.tap(find.text('下一题'));
        await t.pump();
      }
      // 数学已换共通统一结算页（SettlementPanel）：全对（≥1★）时主按钮是下一步（本例没有后续步骤与应用题，
      // 即「回到课」），白底次按钮是「再玩一组」；没到 1★ 时主按钮才是「再练一组」。
      expect(find.text('再玩一组'), findsOneWidget);
      expect(find.text('回到课'), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.byType(SettlementPanel), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/result_math_${w.toInt()}.png'),
      );
    });

    testWidgets('化学结算页 $w', (t) async {
      _size(t, w);
      await _mount(
        t,
        const ChemistryResult(
          correct: 4,
          total: 5,
          learnedCount: 2,
          guideLine: '做得好',
        ),
      );
      await _check(
        t,
        'chemistry',
        w,
        reward: '一次答对 4 / 5 题',
        primary: '回到课程',
        unified: true,
      );
    });

    testWidgets('物理结算页 $w', (t) async {
      _size(t, w);
      const level = ChoiceLevel(
        id: 't',
        title: '测试关',
        correctFeedback: '对',
        wrongFeedback: '再想想',
        texts: {
          'progress': '第 {n} / {total} 题',
          'next': '下一题',
          'summary': '答对 {correct} / {total}',
          'goLearn': '先去学',
          'story': '故事',
          'backToLearn': '回到学习',
          'hint': '先想',
        },
        questions: [
          ChoiceQuestion('甲', options: ['a', 'b'], correctIndex: 0),
        ],
      );
      final lamp = parseLampTexts(
        File('../physics/assets/pep/g8a/data/lamp-ui.json').readAsStringSync(),
      );
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: UiTokens.theme(),
          home: ChoiceLevelPage(lampTexts: lamp, level: level),
        ),
      );
      await t.tap(find.byKey(const Key('choice-option-0')));
      await t.pump();
      await t.tap(find.text('下一题'));
      await t.pump();
      await _check(
        t,
        'physics',
        w,
        reward: '答对 1 / 1',
        primary: '回到课',
        unified: true,
      );
    });

    testWidgets('英语结算页 $w', (t) async {
      _size(t, w);
      await _mount(
        t,
        ResultScaffold(
          learnedNames: const ['apple', 'banana', 'cat'],
          rewardLine: '获得 3 颗星',
          primaryLabel: '再来一组',
          onPrimary: () {},
          onGrowth: () {},
        ),
      );
      await _check(t, 'english', w, reward: '获得 3 颗星', primary: '再来一组');
    });

    testWidgets('语文结算页 $w', (t) async {
      _size(t, w);
      await _mount(
        t,
        ResultScaffold(
          learnedNames: const [],
          rewardLine: '这组你学会了 6 道题，最长连对 6 题',
          primaryLabel: '再玩一次',
          onPrimary: () {},
          onGrowth: () {},
        ),
      );
      await _check(t, 'chinese', w, reward: '最长连对', primary: '再玩一次');
    });
  }
}
