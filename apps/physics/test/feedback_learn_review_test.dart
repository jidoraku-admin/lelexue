import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/feedback_entry.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

// PH-IN-80：课程讲解页（学习关）有报告问题入口，不挡翻页，位置带课号与屏号。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[
{"lessonId":"a","screens":[
 {"type":"phenomenon","text":"现象一"},{"type":"phenomenon","text":"现象二"}]}]}
''';

void main() {
  testWidgets('学习关有入口，不挡下一屏，提交带课号与位置', (t) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final lesson = parseLearnChapter(_raw).first;
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(title: 't', lesson: lesson, texts: texts),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('learn-next')), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('target:单位')));
    await t.tap(find.byKey(const Key('kind:答案不对')));
    await t.tap(find.byKey(const Key('expected:我不确定')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(fake.submitted.single.context.targetId, 'a');
    expect(fake.submitted.single.context.sceneId, 'a:s2');
    expect(fake.submitted.single.context.hasPosition, isTrue);
  });
}
