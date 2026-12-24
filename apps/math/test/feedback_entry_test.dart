// MA-100：纠错评价入口——入口在、不挡操作区、提交带正确位置。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/feedback/math_feedback.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/practice_shell.dart';
import 'package:lelexue_math/tools/tool_pages.dart';
import 'package:lelexue_math/units/final_map.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

void main() {
  late FakeFeedbackClient fake;
  setUp(() {
    fake = FakeFeedbackClient();
    MathFeedback.client = fake;
  });

  testWidgets('玩法页：入口在，不挡操作区，点开表单带位置', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: PracticeShell(
          title: '条块搭长度',
          gameId: 'length',
          unitNo: 2,
          lessonNo: 3,
          body: const Center(child: Text('操作区', key: Key('body'))),
          learn: Future.value(null),
          onLearned: () {},
        ),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('body')), findsOneWidget);
    final btn = t.getRect(find.byKey(const Key('feedbackButton')));
    final body = t.getRect(find.byKey(const Key('body')));
    expect(btn.overlaps(body), isFalse);

    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(find.byType(FeedbackSheet), findsOneWidget);
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.subject, 'math');
    expect(sheet.context.targetKind, FeedbackTargetKind.game);
    expect(sheet.context.targetId, 'length');
    expect(sheet.context.unit, '2');
    expect(sheet.context.lesson, '3');
    expect(sheet.context.hasPosition, isTrue);
    expect(sheet.templates.commonErrors.map((e) => e.id), contains('result'));
  });

  testWidgets('学习页：入口在，带课 id 与单元课', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: const LearnLesson('u2l3', [
            LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['要点']),
          ]),
          unitNo: 2,
          lessonNo: 3,
          onLearned: () {},
        ),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.targetId, 'learn:u2l3');
    expect(sheet.context.unit, '2');
    expect(sheet.context.lesson, '3');
    expect(sheet.context.hasPosition, isTrue);
  });

  test('片页配置：科目、单元、片名', () {
    final f = MathFeedback.forFilm(filmId: 'u2-story', unit: 2);
    expect(f.context.subject, 'math');
    expect(f.context.targetKind, FeedbackTargetKind.video);
    expect(f.context.targetId, 'u2-story');
    expect(f.context.unit, '2');
    expect(f.client, same(fake));
  });

  testWidgets('期末闯关地图：入口在，带玩法 id', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: FinalMapPage(
          stages: const [],
          stageBuilder: (c, s, d) => const SizedBox(),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.targetId, 'final-map');
    expect(sheet.context.subject, 'math');
  });

  testWidgets('工具页：入口在，点开表单', (t) async {
    final tool = unitSpecFor(2)!.tool!;
    await t.pumpWidget(MaterialApp(home: ToolPage(tool: tool)));
    await t.pump();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(find.byType(FeedbackSheet), findsOneWidget);
  });

  testWidgets('课内步骤页：入口在，gameId=lesson-steps，带单元与课', (t) async {
    final raw = File(unitSpecFor(1)!.dataFile!).readAsStringSync();
    final catalog = await t.runAsync(
      () => LessonCatalog.load(
        1,
        (u, k) async => k == LessonStepKind.observe ? raw : null,
      ),
    );
    final lesson = lessonsOfUnit(1).first;
    await t.pumpWidget(
      MaterialApp(
        home: LessonStepsPage(
          lesson: lesson,
          catalog: catalog!,
          openStep: (a, b, c, d) {},
        ),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    final sheet = t.widget<FeedbackSheet>(find.byType(FeedbackSheet));
    expect(sheet.context.targetId, 'lesson-steps');
    expect(sheet.context.unit, '1');
    expect(sheet.context.lesson, '${lesson.lessonNo}');
    expect(sheet.context.hasPosition, isTrue);
  });
}
