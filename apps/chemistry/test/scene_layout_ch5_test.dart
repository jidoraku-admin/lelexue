import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'support/unlocked_storage.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart';

// 化学学科页（场景横幅 + 双栏）与课页（舞台 + 右栏）的版面检查：360 手机、1280/1905 宽屏。
final _unit = {
  'source': '测试数据',
  'authored_by': 'human',
  'lessons': [
    {
      'lessonId': 'chemistry.g9.v1.u01.l1',
      'goal': '学完你能说出物理变化与化学变化的区别。',
      'screens': [
        {'type': 'card', 'text': '蜡烛燃烧时，先熔化，再燃烧。'},
        {
          'type': 'check',
          'text': '',
          'check': {
            'stem': '下列哪个是化学变化？',
            'options': ['蜡烛熔化', '蜡烛燃烧'],
            'answer': 1,
            'replayScreen': 0,
          },
        },
        {
          'type': 'keypoints',
          'text': '',
          'keyPoints': ['有新物质生成的是化学变化'],
        },
      ],
    },
  ],
};

void main() {
  for (final size in [const Size(360, 640), const Size(1280, 800), const Size(1905, 840)]) {
    final w = size.width;
    testWidgets('学科页 $w：场景横幅、继续按钮、进度环，手机单列', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('u-ch5-$w'),
            subject: SubjectCode.chemistry,
            onExit: () {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SceneBanner), findsOneWidget);
      expect(find.byKey(const Key('chem-banner')), findsOneWidget);
      // 入口三项一行小胶囊，高 44–48。
      for (final t in ['学习进度', '复习与提高']) {
        final card = find.ancestor(of: find.text(t), matching: find.byType(Material));
        expect(tester.getSize(card.first).height, inInclusiveRange(44, 48));
      }
      expect(find.textContaining(RegExp(r'\d★ \d+ / \d+')), findsNothing);
      if (w >= 1000) {
        expect(find.byType(ProgressRing), findsOneWidget);
        expect(find.byKey(const Key('chem-progress-card')), findsOneWidget);
        // 左列表右进度：进度卡在列表右侧。
        final ring = tester.getTopLeft(find.byKey(const Key('chem-progress-card')));
        final tx = tester.getTopLeft(find.byKey(const Key('chem-unit-1')));
        expect(ring.dx, greaterThan(tx.dx + 300));
      } else {
        expect(find.byType(ProgressRing), findsNothing);
        // 单列：没有横向溢出，三个入口在一排。
        expect(tester.takeException(), isNull);
      }
      // 单元卡带场景小图（共用 LessonCard.thumb：88×52）。
      expect(tester.getSize(find.byKey(const Key('chem-unit-1-thumb'))), const Size(88, 52));
    });

    testWidgets('课页 $w：舞台 + 目标，页头只一处「第 N / M 屏」', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final lesson = parseLearnUnit(jsonEncode(_unit))['u01.l1']!;
      await tester.pumpWidget(
        MaterialApp(
          home: LearnPage(
            lesson: lesson,
            title: '课题1 物质的变化和性质',
            progress: LearnProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-ch5-l-$w'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('learn-stage')), findsOneWidget);
      expect(find.byKey(const Key('learn-text')), findsOneWidget);
      expect(find.textContaining('第 1 / 3 屏'), findsOneWidget);
      expect(find.text('课题1 物质的变化和性质'), findsWidgets);
      expect(find.byKey(const Key('learn-next')), findsOneWidget);
      if (w >= 960) {
        expect(find.byKey(const Key('learn-side')), findsOneWidget);
        expect(find.byKey(const Key('learn-goal-side')), findsOneWidget);
        expect(find.byKey(const Key('learn-goal')), findsNothing);
        // 题目、图、按钮同屏：下一屏按钮完整在屏内。
        final b = tester.getRect(find.byKey(const Key('learn-next')));
        expect(b.bottom, lessThanOrEqualTo(size.height));
      } else {
        expect(find.byKey(const Key('learn-side')), findsNothing);
        expect(find.byKey(const Key('learn-goal')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('学/练/闯灯点击热区高 ≥ 44', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-ch5-lamp'),
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // 灯在课页上（科目页 → 单元页 → 课页）。
    await openLessonPage(tester, 'u01.l1');
    final taps = find.byKey(const Key('chem-lesson-u01.l1-light-learn-tap'));
    await tester.scrollUntilVisible(taps, 300, scrollable: find.byType(Scrollable).first);
    expect(tester.getSize(taps).height, greaterThanOrEqualTo(44));
  });
}
