import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/story/rest_reminder_banner.dart';

void main() {
  testWidgets('累计满 20 分钟弹出，可关闭', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RestReminderBanner(tick: Duration(minutes: 1))),
    ));
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    for (var i = 0; i < 19; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await tester.pump(const Duration(minutes: 1));
    expect(find.byKey(const Key('rest-reminder')), findsOneWidget);
    expect(find.text('知道了'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rest-reminder-dismiss')));
    await tester.pump();
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
  });
}
