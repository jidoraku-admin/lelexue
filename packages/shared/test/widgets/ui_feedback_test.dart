import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_feedback.dart';
import 'package:shared/widgets/ui_kit.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('答对显示对勾与一个词', (tester) async {
    await tester.pumpWidget(_wrap(const FeedbackBar.correct()));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('答对了'), findsOneWidget);
  });

  testWidgets('答错不出叉号，显示中性看讲解', (tester) async {
    await tester.pumpWidget(_wrap(const FeedbackBar.explain()));
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byIcon(Icons.cancel), findsNothing);
    expect(find.text('看讲解'), findsOneWidget);
  });

  testWidgets('朗读按钮点击才朗读，失败静默', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_wrap(SpeakButton(onSpeak: () async {
      calls++;
      throw StateError('no tts');
    })));
    expect(calls, 0);
    expect(tester.getSize(find.byType(IconButton)).width >= UiTokens.minTouch,
        isTrue);
    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('无朗读能力时按钮隐藏', (tester) async {
    await tester.pumpWidget(_wrap(const SpeakButton(onSpeak: null)));
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('待接入页点回首页', (tester) async {
    var home = 0;
    await tester.pumpWidget(_wrap(EmptyStateView(onHome: () => home++)));
    await tester.tap(find.text('回首页'));
    expect(home, 1);
  });
}
