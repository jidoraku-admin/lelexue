import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('静音开关与音量滑块改动设置', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = FeedbackSettings();
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: FeedbackSettingsPanel(settings: s))));
    expect(s.audible, isTrue);
    await tester.tap(find.byKey(const Key('feedback-mute')));
    await tester.pump();
    expect(s.muted, isTrue);
    expect(find.text('已静音，答题只显示图标和文字'), findsOneWidget);
    expect(
        tester.widget<Slider>(find.byKey(const Key('feedback-volume'))).onChanged,
        isNull);
    await tester.tap(find.byKey(const Key('feedback-mute')));
    await tester.pump();
    await s.setVolume(0.3);
    await tester.pump();
    expect(s.audible, isTrue);
    expect(s.volume, 0.3);
  });
}
