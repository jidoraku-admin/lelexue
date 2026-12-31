import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('课号映射', () {
    expect(explainLessonId('Unit 1', 1), 'u1-a');
    expect(explainLessonId('unit 6', 3), 'u6-c');
    expect(explainLessonId('Unit 1', 4), isNull);
    expect(explainLessonId('Review', 1), isNull);
  });

  testWidgets('讲解页：缺片显示文字兜底，宽屏限宽，学会了返回 true', (tester) async {
    final lesson = (await tester.runAsync(
      () => loadExplainLesson('Unit 1', 1),
    ))!;
    bool? result;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => result = await Navigator.of(c).push<bool>(
              MaterialPageRoute(builder: (_) => ExplainPage(lesson: lesson)),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(find.text('是什么'), findsOneWidget);
    expect(find.byKey(const Key('lx-content-frame')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('english-explain'))).width,
      lessThanOrEqualTo(1200),
    );
    await tester.ensureVisible(find.text('学会了'));
    await tester.ensureVisible(find.text('学会了'));
    await tester.pump();
    await tester.tap(find.text('学会了'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('讲解页：390 宽无溢出，文字兜底可见', (tester) async {
    final lesson = (await tester.runAsync(
      () => loadExplainLesson('Unit 1', 1),
    ))!;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ExplainPage(lesson: lesson)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('english-explain'))).width,
      lessThanOrEqualTo(390),
    );
  });
}
