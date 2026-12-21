// PH-108-c（物理-26）：Boss 与补救关接入测试，补充边界与再挑战流程。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_boss_page.dart';

import 'support/ch01_fixture.dart';

import 'package:material_ui/material_ui.dart';

int _wrongOf(BossQuestion q) => (q.correctIndex + 1) % q.options.length;

BossAttempt _run(bool Function(int i) correctAt) {
  final a = BossAttempt(ch01BossQuestions);
  for (var i = 0; i < ch01BossQuestions.length; i++) {
    final q = ch01BossQuestions[i];
    a.answer(correctAt(i) ? q.correctIndex : _wrongOf(q));
  }
  return a;
}

void main() {
  group('Boss 判定边界', () {
    test('全部答对：无薄弱知识点，生命值归零', () {
      final a = _run((_) => true);
      expect(a.passed, isTrue);
      expect(a.hp, 0);
      expect(a.weakPoints, isEmpty);
    });

    test('全部答错：四个知识点均为薄弱，按 P1→P4 排序', () {
      final a = _run((_) => false);
      expect(a.passed, isFalse);
      expect(a.hp, bossMaxHp);
      expect(a.weakPoints, BossPoint.values);
    });

    test('未答完不判定通过，答完后再作答抛出异常', () {
      final a = BossAttempt(ch01BossQuestions);
      for (var i = 0; i < 6; i++) {
        a.answer(ch01BossQuestions[i].correctIndex);
      }
      expect(a.passed, isFalse);
      a.answer(ch01BossQuestions[6].correctIndex);
      a.answer(ch01BossQuestions[7].correctIndex);
      expect(() => a.answer(0), throwsStateError);
    });

    test('补救题与薄弱知识点一一对应，且不是正式题原题', () {
      final a = _run((i) => i >= 4);
      final rem = remediationFor(a.weakPoints, ch01BossReserve);
      expect(rem.length, a.weakPoints.length);
      for (final q in rem) {
        expect(ch01BossQuestions.contains(q), isFalse);
      }
    });
  });

  group('补救后再挑战', () {
    testWidgets('补救后再挑战，重新从第 1 题开始并可击败 Boss', (tester) async {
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
      Future<void> answer(BossQuestion q, bool ok, bool last) async {
        final idx = ok ? q.correctIndex : _wrongOf(q);
        await tester.tap(find.byKey(Key('boss-option-$idx')));
        await tester.pump();
        await tester.tap(find.text(last ? '查看结果' : '下一题'));
        await tester.pump();
      }

      for (var i = 0; i < 8; i++) {
        await answer(ch01BossQuestions[i], false, i == 7);
      }
      expect(find.textContaining('Boss 未被击败'), findsOneWidget);
      await tester.tap(find.byKey(const Key('boss-remediate')));
      await tester.pump();
      expect(find.textContaining('补救 1 / 4'), findsOneWidget);

      for (final p in BossPoint.values) {
        final q = ch01BossReserve[p]!;
        await tester.tap(find.byKey(Key('rem-option-${q.correctIndex}')));
        await tester.pump();
        await tester.tap(find.text('下一题'));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('boss-retry')));
      await tester.pump();
      expect(find.textContaining('第 1 / 8 题'), findsOneWidget);

      for (var i = 0; i < 8; i++) {
        await answer(ch01BossQuestions[i], true, i == 7);
      }
      expect(find.textContaining('击败 Boss'), findsOneWidget);
    });
  });
}
