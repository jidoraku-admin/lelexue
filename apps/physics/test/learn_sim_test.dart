import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-15：学习屏嵌入只读模拟；不产生学完回调，可调档、可播放。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[{"lessonId":"ch01-l4","screens":[
 {"type":"sim","text":"调一调","simId":"ch01_observation_slope"},
 {"type":"keypoints","keyPoints":["要点甲","要点乙","要点丙"]}]}]}
''';

String _readout(WidgetTester t) =>
    (t.widget(
      find.descendant(
        of: find.byKey(const Key('learn-sim-readout')),
        matching: find.byType(Text),
      ),
    ) as Text)
        .data!;

void main() {
  testWidgets('sim 屏嵌入只读斜面模拟，调档读数变化，播放可用', (t) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var learned = 0;
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          title: '测试',
          lesson: parseLearnChapter(_raw).single,
          onLearned: () => learned++,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-sim')), findsOneWidget);
    final before = _readout(t);
    final slider = t.widget<Slider>(find.byKey(const Key('learn-sim-slider')));
    slider.onChanged!(slider.max);
    await t.pump();
    expect(_readout(t), isNot(before));
    await t.tap(find.byKey(const Key('obs-sim-play')));
    await t.pump(const Duration(seconds: 1));
    expect(learned, 0);
    await t.pumpAndSettle(const Duration(seconds: 1));
  });
}
