import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/lesson_lights.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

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

  testWidgets('灯色使用 v2 令牌', (t) async {
    await t.pumpWidget(_w(true, false, false));
    final icons = t.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons[0].color, LxColors.sun);
    expect(icons[1].color, LxColors.starOff);
  });

  testWidgets('CH-203：点灯回调灯名；没传回调时不可点', (t) async {
    final taps = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonLights(
            learned: false,
            practiced: false,
            challenged: false,
            onTap: taps.add,
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('lamp-tap-学')));
    await t.tap(find.byKey(const ValueKey('lamp-tap-练')));
    await t.tap(find.byKey(const ValueKey('lamp-tap-闯')));
    expect(taps, ['学', '练', '闯']);
    await t.pumpWidget(_w(false, false, false));
    expect(find.byKey(const ValueKey('lamp-tap-学')), findsNothing);
  });

  testWidgets('CH-203：点灯回调灯名；没传回调时不可点', (t) async {
    final taps = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonLights(
            learned: false,
            practiced: false,
            challenged: false,
            onTap: taps.add,
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('lamp-tap-学')));
    await t.tap(find.byKey(const ValueKey('lamp-tap-练')));
    await t.tap(find.byKey(const ValueKey('lamp-tap-闯')));
    expect(taps, ['学', '练', '闯']);
    await t.pumpWidget(_w(false, false, false));
    expect(find.byKey(const ValueKey('lamp-tap-学')), findsNothing);
  });
}
