import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss/basket_boss.dart';
import 'package:lelexue_physics/ch01_boss_page.dart';

import 'support/ch01_fixture.dart';
import 'support/settlement_expect.dart';

import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Widget _app() => MaterialApp(
  home: buildSubjectEntry(
    expandPractice: true,
    userId: UserId('test-student'),
    subject: SubjectCode.physics,
    onExit: () {},
    learnData: Future.value(const {}),
  ),
);

int _wrongOf(BossQuestion q) => (q.correctIndex + 1) % q.options.length;

Future<void> _answer(
  WidgetTester t,
  BossQuestion q, {
  required bool correct,
  required bool last,
}) async {
  final idx = correct ? q.correctIndex : _wrongOf(q);
  await t.tap(find.byKey(Key('boss-option-$idx')));
  await t.pump();
  await t.tap(find.text(last ? '查看结果' : '下一题'));
  await t.pump();
}

void main() {
  group('判定逻辑', () {
    test('通关后列出刚才用到的道理（PH-IN-18）', () {
      final a = BossAttempt(ch01BossQuestions);
      for (var i = 0; i < 8; i++) {
        a.answer(
          i < 6
              ? ch01BossQuestions[i].correctIndex
              : _wrongOf(ch01BossQuestions[i]),
        );
      }
      expect(a.usedPoints, isNotEmpty);
      for (final p in a.usedPoints) {
        expect(ch01BossTexts['point.${p.name}.principle'], isNotEmpty);
      }
    });

    test('知识点名称与道理文案在数据里齐全（PH-IN-24）', () {
      for (final p in BossPoint.values) {
        expect(ch01BossTexts['point.${p.name}.title'], isNotEmpty);
        expect(ch01BossTexts['point.${p.name}.principle'], isNotEmpty);
      }
    });

    test('正式题共 8 题，每个知识点至少 2 题，备用题覆盖四个知识点', () {
      expect(ch01BossQuestions.length, bossMaxHp);
      for (final p in BossPoint.values) {
        expect(ch01BossQuestions.where((q) => q.point == p).length, 2);
        expect(ch01BossReserve[p]!.point, p);
      }
    });

    test('答对 6 题即通过，答对 5 题未通过', () {
      final pass = BossAttempt(ch01BossQuestions);
      for (var i = 0; i < 8; i++) {
        pass.answer(
          i < 6
              ? ch01BossQuestions[i].correctIndex
              : _wrongOf(ch01BossQuestions[i]),
        );
      }
      expect(pass.finished, isTrue);
      expect(pass.damage, 6);
      expect(pass.hp, 2);
      expect(pass.passed, isTrue);

      final fail = BossAttempt(ch01BossQuestions);
      for (var i = 0; i < 8; i++) {
        fail.answer(
          i < 5
              ? ch01BossQuestions[i].correctIndex
              : _wrongOf(ch01BossQuestions[i]),
        );
      }
      expect(fail.passed, isFalse);
      expect(fail.hp, 3);
    });

    test('薄弱知识点按错题数降序，次数相同按关卡顺序', () {
      final attempt = BossAttempt(ch01BossQuestions);
      // 错题：第 1 题 P1、第 2 题 P2、第 3 题 P3、第 5 题 P1（P1 错两次）
      final wrongAt = {0, 1, 2, 4};
      for (var i = 0; i < 8; i++) {
        final q = ch01BossQuestions[i];
        attempt.answer(wrongAt.contains(i) ? _wrongOf(q) : q.correctIndex);
      }
      expect(attempt.weakPoints, [BossPoint.p1, BossPoint.p2, BossPoint.p3]);
    });

    test('补救题只取薄弱知识点的备用题', () {
      final rem = remediationFor([BossPoint.p3, BossPoint.p4], ch01BossReserve);
      expect(rem.map((q) => q.point).toList(), [BossPoint.p3, BossPoint.p4]);
    });
  });

  group('页面流程', () {
    testWidgets('入口可进入 Boss 页', (tester) async {
      await tester.pumpWidget(_app());
      await tester.scrollUntilVisible(find.text('第一章 章 Boss：机械运动综合挑战'), 600);
      // 学科页左栏整列一次建好，scrollUntilVisible 只保证「已建出」，再滚到可点位置。
      await tester.ensureVisible(find.text('第一章 章 Boss：机械运动综合挑战'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('第一章 章 Boss：机械运动综合挑战'));
      await tester.pumpAndSettle();
      // PH-IN-110：入口的章 Boss 已换成归类闯关。
      expect(find.byType(BasketBossPage), findsOneWidget);
      expect(find.textContaining('第 1 / 4 轮'), findsOneWidget);
    });

    testWidgets('全部答对即击败 Boss', (tester) async {
      // 外框改共通 LessonScaffold 后顶栏占高，加高测试屏避免按钮落在屏外。
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Ch01BossPage(
            questions: ch01BossQuestions,
            reserve: ch01BossReserve,
            texts: ch01BossTexts,
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await _answer(
          tester,
          ch01BossQuestions[i],
          correct: true,
          last: i == 7,
        );
      }
      expect(find.textContaining('击败 Boss'), findsOneWidget);
      expectSettlementShown();
    });

    testWidgets('失败后显示薄弱知识点，补救全部答对后可再次挑战', (tester) async {
      // 外框改共通 LessonScaffold 后顶栏占高，加高测试屏避免按钮落在屏外。
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Ch01BossPage(
            questions: ch01BossQuestions,
            reserve: ch01BossReserve,
            texts: ch01BossTexts,
          ),
        ),
      );
      // 前 3 题答错（P1、P2、P3），其余答对：造成 5 点伤害，未通过
      for (var i = 0; i < 8; i++) {
        await _answer(
          tester,
          ch01BossQuestions[i],
          correct: i >= 3,
          last: i == 7,
        );
      }
      expect(find.textContaining('Boss 未被击败'), findsOneWidget);
      expect(
        find.textContaining('P1 刻度尺读数、P2 平均速度计算、P3 匀速与变速'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('boss-remediate')));
      await tester.pump();
      expect(find.textContaining('补救 1 / 3：P1 刻度尺读数'), findsOneWidget);

      // 补救第 1 题先答错，给出解释并可再试
      await tester.tap(find.byKey(const Key('rem-option-0')));
      await tester.pump();
      expect(find.textContaining('未答对'), findsOneWidget);
      await tester.tap(find.text('再试一次'));
      await tester.pump();

      final r1 = ch01BossReserve[BossPoint.p1]!;
      await tester.tap(find.byKey(Key('rem-option-${r1.correctIndex}')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();

      for (final p in [BossPoint.p2, BossPoint.p3]) {
        final q = ch01BossReserve[p]!;
        await tester.tap(find.byKey(Key('rem-option-${q.correctIndex}')));
        await tester.pump();
        await tester.tap(find.text('下一题'));
        await tester.pump();
      }

      expect(find.textContaining('补救完成'), findsOneWidget);
      await tester.tap(find.byKey(const Key('boss-retry')));
      await tester.pump();
      expect(find.textContaining('第 1 / 8 题'), findsOneWidget);
    });
  });
}
