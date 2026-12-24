import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_boss_page.dart';
import 'package:lelexue_physics/ch04_mirror_aim_page.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/ch04_reflection_observation_page.dart';
import 'package:lelexue_physics/ch05_lens_concept_page.dart';
import 'package:lelexue_physics/ch06_density_observation_page.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh_page.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/feedback_entry.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

import 'support/ch01_fixture.dart';
import 'support/lamp_texts_fixture.dart';

// PH-IN-80：报告问题入口挂在玩法页顶栏；位置信息正确，提交带本科模板项。
void main() {
  _templateEntryCheck();
  testWidgets('选择关页有入口，不挡选项，位置带关卡 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final level = const ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/ch01_application.json').readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: level),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('choice-option-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    expect(fake.submitted.single.context.targetId, level.id);
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  testWidgets('P2 玩法页有入口，不挡作答区，提交带玩法 id 与位置', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('p2-answer')), findsOneWidget);

    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();

    expect(fake.submitted, hasLength(1));
    final s = fake.submitted.single;
    expect(s.context.subject, 'physics');
    expect(s.context.targetId, 'p2_speed');
    expect(s.context.targetKind, FeedbackTargetKind.game);
    expect(s.context.hasPosition, isTrue);
    expect(s.wrongTarget, 'unit');
  });

  testWidgets('第一章 Boss 页有入口，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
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
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('boss-option-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    expect(fake.submitted.single.context.targetId, 'ch01_boss');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  test('本科模板：实验步骤与单位', () {
    expect(physicsFeedbackTemplates.commonErrors.map((e) => e.id), [
      'step',
      'unit',
    ]);
  });

  testWidgets('第四章反射观察页有入口，不挡操作区，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = parseReflectionData(
      File('assets/pep/g8a/data/ch04-observation-reflection.json')
          .readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(home: Ch04ReflectionObservationPage(data: data)),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('refl-rel-equal')), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    expect(
      fake.submitted.single.context.targetId,
      'ch04_reflection_observation',
    );
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  testWidgets('第五章透镜概念页有入口，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final level = const ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/ch05-lens-concept.json').readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(home: Ch05LensConceptPage(level: level)),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    expect(fake.submitted.single.context.targetId, 'ch05_lens_concept');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  Future<void> submitReport(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
  }

  testWidgets('第六章密度观察页有入口，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final src = File('assets/pep/g8a/data/ch06-observation-density.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(home: Ch06DensityObservationPage(source: src)),
    );
    await tester.pump();
    expect(find.byKey(const Key('dens-opt-0')), findsOneWidget);
    await submitReport(tester);
    expect(fake.submitted.single.context.targetId, 'ch06_density_observation');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  testWidgets('称量台页有入口，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: T6WeighPage(
          source: File('assets/pep/g8a/data/weigh_appraise.json')
              .readAsStringSync(),
          tableSource: File('assets/pep/g8a/data/substance_table.json')
              .readAsStringSync(),
        ),
      ),
    );
    await tester.pump();
    await submitReport(tester);
    expect(fake.submitted.single.context.targetId, 't6_weigh');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });

  testWidgets('第四章转镜子引光页有入口，位置带玩法 id', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Ch04MirrorAimPage()));
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(fake.submitted.single.context.targetId, 'ch04_mirror_aim');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });
}

// PH-IN-80：实验谜题与 8 个模板页的主界面都挂了报告入口（LessonScaffold.report 槽）。
void _templateEntryCheck() {
  test('实验谜题与模板页主界面接入报告入口', () {
    const files = {
      'lib/ch01_lab_puzzle.dart': 'ch01_lab_puzzle',
      'lib/templates/t1_param/speed_track_page.dart': 't1_speed_track',
      'lib/templates/t1_param/frame_window_page.dart': 't1_frame_window',
      'lib/templates/t1_param/pitch_console_page.dart': 't1_pitch_console',
      'lib/templates/t2_light/t2_light_page.dart': 't2_light_path',
      'lib/templates/t2_light/camera_studio_page.dart': 't2_camera_studio',
      'lib/templates/t3_gauge/t3_gauge_page.dart': 't3_gauge',
      'lib/templates/t4_curve/state_conveyor_page.dart': 't4_state_conveyor',
      'lib/templates/t4_curve/t4_curve_page.dart': 't4_curve',
    };
    files.forEach((path, id) {
      final s = File(path).readAsStringSync();
      expect(s, contains("targetId: '$id'"), reason: path);
      expect(s, contains('report: physicsReportButton('), reason: path);
    });
  });
}
