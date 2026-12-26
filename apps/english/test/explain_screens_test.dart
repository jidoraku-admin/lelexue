import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:lelexue_english/ui/explain_screens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('复数词退回单数找图标（apples→apple）', () {
    final one = explainScreenVisual('apple', Icons.menu_book);
    final many = explainScreenVisual('apples', Icons.menu_book);
    expect(one.icons, isNotEmpty);
    expect(many.icons, contains(one.icons.first));
    expect(many.words, isNotEmpty);
  });

  test('没有专门图标但有插画的词（elephant）用插画配图', () {
    final v = explainScreenVisual('elephant', Icons.menu_book);
    expect(v.words, ['elephant']);
    expect(v.arts.single, endsWith('elephant.svg'));
  });

  testWidgets('本屏无英文词时，兜底配图仍给出专门图标', (tester) async {
    final lesson = (await tester.runAsync(
      () => loadExplainLesson('Unit 1', 1),
    ))!;
    final v = explainLessonVisual(lesson, '请看这里', Icons.menu_book);
    expect(v.icons, isNotEmpty);
  });

  testWidgets('第一单元每屏有配图，无纯文字屏', (tester) async {
    for (var n = 1; n <= 3; n++) {
      final lesson = (await tester.runAsync(
        () => loadExplainLesson('Unit 1', n),
      ))!;
      for (final s in lesson.script.sections) {
        final v = explainScreenVisual(s.value, Icons.menu_book);
        expect(v.icons, isNotEmpty, reason: '${lesson.lessonId} ${s.key}');
      }
    }
  });

  for (final (name, size) in [
    ('手机 390×844', const Size(390, 844)),
    ('网页 1280×800', const Size(1280, 800)),
  ]) {
    testWidgets('点喇叭朗读本屏英文，演示屏是操作提示（$name）', (tester) async {
      final lesson = (await tester.runAsync(
        () => loadExplainLesson('Unit 1', 1),
      ))!;
      final spoken = <String>[];
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EnglishExplainScreens(
                lesson: lesson,
                speak: (t) async => spoken.add(t),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('explainVisual-演示')), findsOneWidget);
      expect(find.textContaining('动手试一试：'), findsOneWidget);
      await tester.tap(find.byKey(const Key('explainSpeaker-是什么')));
      await tester.pump(const Duration(seconds: 10));
      expect(spoken, contains('Hello'));
      spoken.clear();
      await tester.tap(find.byKey(const Key('explainTap-是什么-0')));
      await tester.pump();
      expect(spoken.length, 1, reason: '点配图读出对应单词');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('没有配音的屏：喇叭用设备朗读兜底读本屏文字', (tester) async {
    final lesson = (await tester.runAsync(
      () => loadExplainLesson('Unit 1', 1),
    ))!;
    final device = <String>[];
    final spoken = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EnglishExplainScreens(
              lesson: lesson,
              audioKeys: const <String>{},
              speak: (t) async => spoken.add(t),
              deviceSpeak: (t) async => device.add(t),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('explainSpeaker-是什么')));
    await tester.pump();
    expect(spoken, isEmpty);
    expect(device.length, 1);
    expect(device.first, isNotEmpty);
  });
}
