import 'support/lamp_texts_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/lamp_guide.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(LampController c) => MaterialApp(
      home: Scaffold(body: LampGuide(controller: c, hintText: '提示语')),
    );

void main() {
  testWidgets('答错先提问并给原理解释，不含正确答案；点气泡关闭', (tester) async {
    final c = LampController(texts: testLampTexts);
    await tester.pumpWidget(_host(c));
    c.wrong('速度是路程除以时间');
    await tester.pump();
    expect(c.state, LampState.wrong);
    expect(find.textContaining(testLampTexts['askWrong']), findsOneWidget);
    expect(find.textContaining('速度是路程除以时间'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lamp-bubble')));
    await tester.pump();
    expect(find.byKey(const Key('lamp-bubble')), findsNothing);
    expect(c.state, LampState.idle);
    c.dispose();
  });

  testWidgets('答对鼓励，2 秒后回待机', (tester) async {
    final c = LampController(texts: testLampTexts);
    await tester.pumpWidget(_host(c));
    c.correct();
    await tester.pump();
    expect(c.state, LampState.cheer);
    await tester.pump(const Duration(seconds: 2));
    expect(c.state, LampState.idle);
    c.dispose();
  });

  testWidgets('点灯灯给提示；20 秒无操作自动提示', (tester) async {
    final c = LampController(texts: testLampTexts);
    await tester.pumpWidget(_host(c));
    await tester.tap(find.byKey(const Key('lamp-tap')));
    await tester.pump();
    expect(c.state, LampState.hint);
    expect(find.textContaining('提示语'), findsOneWidget);
    c.closeBubble();
    await tester.pump(const Duration(seconds: 21));
    expect(c.state, LampState.hint);
    c.dispose();
  });

  test('概念动画模式忽略答错', () {
    final c = LampController(texts: testLampTexts, conceptOnly: true);
    c.wrong('x');
    expect(c.state, LampState.idle);
    expect(c.bubble, isNull);
    c.dispose();
  });
}
