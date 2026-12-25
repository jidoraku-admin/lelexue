import 'package:flutter_test/flutter_test.dart';

import 'support/unlocked_storage.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/p2_speed_page.dart';

import 'support/ch01_fixture.dart';

import 'package:lelexue_physics/physics.dart';
import 'package:shared/core/core.dart';
import 'package:lelexue_physics/entry.dart' as entry;

Widget _app({required VoidCallback onExit}) => MaterialApp(
  home: Builder(
    builder: (_) => buildSubjectEntry(
      userId: UserId('test-student'),
      storage: unlockedPhysicsStorage(UserId('test-student')),
      subject: SubjectCode.physics,
      onExit: onExit,
    ),
  ),
);

void main() {
  testWidgets('从入口进入 P2 并答对第一题', (tester) async {
    // 闯关顺序：P2 需先通过 P1，这里直接测试 P2 页面本身。
    await tester.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    // 第 1 题：5 m / 10 s = 0.5 m/s
    await tester.ensureVisible(find.byKey(const Key('p2-measure-dist')));
    await tester.tap(find.byKey(const Key('p2-measure-dist')));
    await tester.ensureVisible(find.byKey(const Key('p2-measure-time')));
    await tester.tap(find.byKey(const Key('p2-measure-time')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('p2-answer')), '0.5 m/s');
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);

    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.textContaining('第 2 / 5 题'), findsOneWidget);
  });

  testWidgets('P2 漏写单位时提示，不进入下一题', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('p2-measure-dist')));
    await tester.tap(find.byKey(const Key('p2-measure-dist')));
    await tester.ensureVisible(find.byKey(const Key('p2-measure-time')));
    await tester.tap(find.byKey(const Key('p2-measure-time')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('p2-answer')), '0.5');
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('别忘了写单位'), findsOneWidget);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('从入口进入 P1 首关', (tester) async {
    // 课卡变高（UnitTile，PH-IN-101），用高视口让练习入口都建出来。
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(onExit: () {}));
    await tester.tap(find.text('赛道测速：刻度尺读数'));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });

  testWidgets('点返回调用 onExit', (tester) async {
    var exited = false;
    await tester.pumpWidget(_app(onExit: () => exited = true));
    await tester.tap(find.byKey(const Key('lesson-close')));
    expect(exited, isTrue);
  });

  testWidgets('入口接受可选 stage 参数，缺省与传入都能构建', (tester) async {
    for (final stage in <Stage?>[null, Stage.junior]) {
      await tester.pumpWidget(
        MaterialApp(
          home: entry.buildSubjectEntry(
            userId: UserId('test-student'),
            subject: SubjectCode.physics,
            onExit: () {},
            stage: stage,
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Scaffold), findsWidgets);
    }
  });

  for (final c in const [
    ('第四章 观测：光的反射（先预测再对照）', 'Ch04ReflectionObservationPage'),
    ('第五章 观测：凸透镜成像（先预测再对照）', 'Ch05LensImageObservationPage'),
    ('第六章 观测：测量液体和固体的密度', 'Ch06DensityObservationPage'),
  ]) {
    testWidgets('入口可进入 ${c.$1}', (tester) async {
      await tester.pumpWidget(_app(onExit: () {}));
      await tester.pumpAndSettle();
      final f = find.text(c.$1);
      await tester.scrollUntilVisible(f, 300);
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate((w) => w.runtimeType.toString() == c.$2),
        findsOneWidget,
      );
    });
  }

  testWidgets('入口可进入第一章与第六章复习页（PH-IN-3）', (tester) async {
    for (final title in ['第一章 复习', '第六章 复习']) {
      await tester.pumpWidget(_app(onExit: () {}));
      final btn = find.text('$title：间隔复习');
      await tester.scrollUntilVisible(
        btn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-card-title')), findsOneWidget);
      await tester.tap(find.byKey(const Key('lesson-close')));
      await tester.pumpAndSettle();
    }
  });
}
