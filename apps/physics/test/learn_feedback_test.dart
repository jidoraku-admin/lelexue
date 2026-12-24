import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/feedback_entry.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

// PH-IN-80：学习关（讲解屏）顶栏有报告问题入口，不挡操作区，位置带课号与屏号。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[
 {"type":"phenomenon","text":"现象"},
 {"type":"card","text":"规律","formula":"v = s / t"},
 {"type":"keypoints","keyPoints":["要点甲","要点乙","要点丙"]}]}]}
''';

void main() {
  testWidgets('学习关有入口，不挡下一步，提交带课号与屏号', (tester) async {
    final fake = FakeFeedbackClient();
    physicsFeedbackClient = fake;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lesson = parseLearnChapter(_raw).first;
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(title: '测试', lesson: lesson, texts: texts),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('learn-next')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:单位')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    final c = fake.submitted.single.context;
    expect(c.targetId, 'ch01-l1');
    expect(c.sceneId, 'ch01-l1#screen2');
    expect(c.hasPosition, isTrue);
  });
}
