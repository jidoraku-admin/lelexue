import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

// MA-46-e：课站点「学、练、闯」三盏灯。
void main() {
  Future<void> show(WidgetTester t, bool l, bool p, bool c) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: LessonLamps(learned: l, practiced: p, challenged: c),
      ),
    ),
  );

  testWidgets('全未完成：三盏都灭', (t) async {
    await show(t, false, false, false);
    for (final n in ['学', '练', '闯']) {
      expect(find.byKey(Key('lamp-$n-off')), findsOneWidget);
      expect(find.text(n), findsOneWidget);
    }
    expect(find.byKey(const Key('lamp-学-on')), findsNothing);
  });

  testWidgets('学完并练到 1★：学、练亮，闯灭', (t) async {
    await show(t, true, true, false);
    expect(find.byKey(const Key('lamp-学-on')), findsOneWidget);
    expect(find.byKey(const Key('lamp-练-on')), findsOneWidget);
    expect(find.byKey(const Key('lamp-闯-off')), findsOneWidget);
  });
}
