import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/analytics_recorder.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/ui/first_experience_flow.dart';
import 'package:lelexue_english/ui/opening_page.dart';
import 'package:material_ui/material_ui.dart';

class _MemStore implements AnalyticsQueueStore {
  List<String> lines = [];
  @override
  Future<List<String>> read() async => [...lines];
  @override
  Future<void> write(List<String> l) async => lines = l;
}

void main() {
  const q = ChooseQuestion(
    id: 'q1',
    stem: 'apple 是什么？',
    options: ['苹果', '香蕉', '橙子'],
    answerIndex: 0,
    explanation: '',
  );

  testWidgets('开场 → 返回 → 首个据点 → 点亮后上报并回调', (tester) async {
    final store = _MemStore();
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FirstExperienceFlow(
          questions: const [q],
          recorder: AnalyticsRecorder(store: store),
          onDone: () => done = true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OpeningPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(OpeningPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fo-stem')), findsOneWidget);
    await tester.tap(find.byKey(const Key('fo-option-0')));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(done, isTrue);
    expect(store.lines.single, contains('first_outpost_complete'));
  });
}
