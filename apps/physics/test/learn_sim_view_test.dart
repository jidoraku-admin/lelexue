import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

const _lesson = LearnLesson(
  lessonId: 'ch01-l3',
  screens: [
    LearnScreen(
      type: LearnScreenType.sim,
      text: '先猜再看。',
      simId: 'ch01_observation',
    ),
    LearnScreen(type: LearnScreenType.keypoints, text: '', keyPoints: ['a']),
  ],
);

void main() {
  testWidgets('学习屏播放只读模拟：拖档位读数变化', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: LearnLessonPage(title: '速度', lesson: _lesson),
      ),
    );
    await t.pumpAndSettle();
    final slider = find.byKey(const Key('learn-sim-slider'));
    expect(slider, findsOneWidget);
    String readout() =>
        t.widget<Text>(find.byKey(const Key('learn-sim-readout'))).data!;
    final before = readout();
    final w = t.widget<Slider>(slider);
    w.onChanged!(w.max);
    await t.pumpAndSettle();
    expect(readout(), isNot(before));
  });

  testWidgets('未知 simId 只显示文字，不拦学习', (t) async {
    const l = LearnLesson(
      lessonId: 'x',
      screens: [
        LearnScreen(type: LearnScreenType.sim, text: '看。', simId: 'nope'),
      ],
    );
    await t.pumpWidget(
      const MaterialApp(
        home: LearnLessonPage(title: 't', lesson: l),
      ),
    );
    expect(find.text('看。'), findsOneWidget);
    expect(find.byKey(const Key('learn-sim-slider')), findsNothing);
  });
}
