import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-15：学习屏内嵌第一章只读模拟（不带 Scaffold、不产生掌握事件）。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[{"lessonId":"ch01-l4","screens":[
 {"type":"sim","simId":"ch01_observation","text":"先猜再看"},
 {"type":"keypoints","keyPoints":["甲","乙","丙"]}]}]}
''';

void main() {
  testWidgets('sim 屏嵌入观测模拟：先预测，再出现档位滑块', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final lesson = parseLearnChapter(_raw).first;
    await t.pumpWidget(
      MaterialApp(home: LearnLessonPage(title: '测', lesson: lesson)),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-sim-ch01')), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    await t.tap(find.byKey(const Key('obs-predict-faster')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('obs-slider')), findsOneWidget);
  });

  // PH-IN-39 R0：熔化曲线只读嵌入（无额外 Scaffold）。
  testWidgets('ch03_melting 只读嵌入：预测后可步进', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('ch03_melting_observation'))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-sim-ch03_melting_observation')),
        findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    await t.tap(find.byKey(const Key('melt-predict-rising')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('melt-step')), findsOneWidget);
  });
}
