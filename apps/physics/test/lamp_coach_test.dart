import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/lamp_coach.dart';
import 'package:lelexue_physics/lamp/lamp_state_machine.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(LampCoachController c, {bool conceptOnly = false}) => MaterialApp(
      home: Scaffold(
        body: LampCoach(
            controller: c, hintText: '先想分度值', conceptOnly: conceptOnly),
      ),
    );

void main() {
  testWidgets('答错先问再讲，气泡可关闭', (t) async {
    final c = LampCoachController();
    await t.pumpWidget(_host(c));
    c.fire(LampEvent.onWrong, text: lampWrongText('你觉得是哪里不一样？', '原理'));
    await t.pump();
    expect(find.textContaining('你觉得是哪里不一样？'), findsOneWidget);
    await t.tap(find.byKey(const Key('lamp-bubble-close')));
    await t.pump();
    expect(find.byKey(const Key('lamp-bubble')), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('点灯灯给提示；概念动画模式忽略答错', (t) async {
    final c = LampCoachController();
    await t.pumpWidget(_host(c, conceptOnly: true));
    c.fire(LampEvent.onWrong, text: 'x');
    await t.pump();
    expect(find.byKey(const Key('lamp-bubble')), findsNothing);
    await t.tap(find.byKey(const Key('lamp-tap')));
    await t.pump();
    expect(find.text('先想分度值'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('停留 20 秒自动提示', (t) async {
    final c = LampCoachController();
    await t.pumpWidget(_host(c));
    await t.pump(const Duration(seconds: 21));
    expect(find.text('先想分度值'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });
}
