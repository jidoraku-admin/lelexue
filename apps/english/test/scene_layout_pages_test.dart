import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 英语学科页、课页（学）按数学样板铺开：横幅 + 双栏 + 舞台卡，360 与 1280/1905 都不溢出。
void main() {
  setUp(() {
    SpeechPlayer.enabled = false;
    SharedPreferences.setMockInitialValues({});
  });

  final scripts = parseLearnScripts(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  );

  Future<void> pumpSubject(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: UnitListPage()));
    for (
      var i = 0;
      i < 300 && find.byKey(const Key('english-banner')).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  // 三个宽度放在同一个用例里依次检查：单元索引等数据读取有进程内缓存，分开跑会拿到上一用例的异步队列。
  testWidgets('学科页 360 / 1280 / 1905：横幅、单元卡、进度卡', (t) async {
    for (final size in const [
      Size(360, 640),
      Size(1280, 800),
      Size(1905, 840),
    ]) {
      await t.pumpWidget(const SizedBox());
      await pumpSubject(t, size);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('english-banner')), findsOneWidget);
      expect(find.byType(SceneBanner), findsOneWidget);
      expect(find.byKey(const Key('english-continue')), findsOneWidget);
      expect(find.byType(UnitTile), findsWidgets);
      expect(find.byType(ProgressRing), findsOneWidget);
      // 题量不给孩子看：横幅与单元卡里没有「题」字样。
      expect(find.textContaining('题'), findsNothing);
      // 宽屏：进度卡在目录右侧；窄屏：在目录下面。
      final card = t.getTopLeft(find.byKey(const Key('english-progress-card')));
      final first = t.getTopLeft(find.byType(UnitTile).first);
      if (size.width >= 1000) {
        expect(card.dx, greaterThan(first.dx + 300));
      } else {
        expect(card.dx, first.dx);
      }
      // 单元卡行高 ≥ 64。
      expect(
        t.getSize(find.byType(UnitTile).first).height,
        greaterThanOrEqualTo(64),
      );
    }
  });

  Future<void> pumpLearn(WidgetTester t, Size size, int screen) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnFlowPage(
          key: UniqueKey(),
          script: scripts[1]!,
          initialScreen: screen,
          title: 'Unit 1 · Lesson 1',
          unitLessons: const [
            LearnSideLesson('Lesson 1', false),
            LearnSideLesson('Lesson 2', false),
            LearnSideLesson('Lesson 3', false),
          ],
          currentLesson: 0,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
  }

  for (final size in const [
    Size(360, 640),
    Size(390, 844),
    Size(768, 1024),
    Size(1280, 800),
    Size(1905, 840),
  ]) {
    testWidgets('课页 ${size.width.toInt()}：舞台卡、按钮可见、不溢出', (t) async {
      for (var screen = 0; screen < scripts[1]!.screens.length + 1; screen++) {
        await pumpLearn(t, size, screen);
        expect(t.takeException(), isNull, reason: 'screen $screen');
        expect(find.byKey(const Key('learn-stage')), findsOneWidget);
        // 页头只留一处「第 N / M 屏」。
        expect(find.textContaining('屏'), findsWidgets);
        final onPoints = screen >= scripts[1]!.screens.length;
        final btn = find.byKey(Key(onPoints ? 'learn-complete' : 'learn-next'));
        if (size.width >= 1000) {
          // 宽屏同屏：主按钮完全在视口内。
          final r = t.getRect(btn);
          expect(
            r.bottom,
            lessThanOrEqualTo(size.height + 4),
            reason: '$screen',
          );
          expect(find.byKey(const Key('learn-side')), findsOneWidget);
        } else if (!onPoints) {
          expect(t.getRect(btn).bottom, lessThanOrEqualTo(size.height));
          expect(find.byKey(const Key('learn-side')), findsNothing);
        }
      }
    });
  }

  testWidgets('宽屏右栏显示本课目标与单元课表', (t) async {
    await pumpLearn(t, const Size(1905, 840), 0);
    expect(find.byKey(const Key('learn-goal-side')), findsOneWidget);
    expect(find.text('Lesson 2'), findsOneWidget);
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });
}
