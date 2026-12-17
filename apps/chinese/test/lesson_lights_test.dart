import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/lesson_lights.dart';
import 'package:material_ui/material_ui.dart';

Widget _w(bool a, bool b, bool c) => MaterialApp(
  home: Scaffold(
    body: LessonLights(learned: a, practiced: b, challenged: c),
  ),
);

void main() {
  testWidgets('三盏灯按状态分别亮灭', (t) async {
    await t.pumpWidget(_w(true, false, false));
    expect(find.byKey(const ValueKey('light-学-on')), findsOneWidget);
    expect(find.byKey(const ValueKey('light-练-off')), findsOneWidget);
    expect(find.byKey(const ValueKey('light-闯-off')), findsOneWidget);
    await t.pumpWidget(_w(true, true, true));
    expect(find.byKey(const ValueKey('light-闯-on')), findsOneWidget);
  });
}
