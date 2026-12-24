import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' hide FeedbackSheet;
import 'package:shared/widgets/widgets.dart';

class _Fake implements FeedbackSoundBackend {
  final played = <Uint8List>[];
  @override
  Future<void> playWav(Uint8List wav) async => played.add(wav);
}

Widget _wrap(Widget c) => MaterialApp(home: Scaffold(body: c));

void main() {
  tearDown(() => FeedbackSound.instance = null);

  testWidgets('FeedbackSheet 答对：有默认实例时发声，无静音标', (tester) async {
    final be = _Fake();
    FeedbackSound.instance =
        FeedbackSound(settings: FeedbackSettings(), backend: be);
    await tester.pumpWidget(_wrap(const FeedbackSheet.correct()));
    await tester.pumpAndSettle();
    expect(find.text('✓ 答对了！'), findsOneWidget);
    expect(be.played.length, 1);
    expect(find.byKey(const Key('feedback-silent-hint')), findsNothing);
  });

  testWidgets('FeedbackSheet 答错：静音时不发声，显示可见替代', (tester) async {
    final be = _Fake();
    FeedbackSound.instance =
        FeedbackSound(settings: FeedbackSettings(muted: true), backend: be);
    await tester.pumpWidget(
        _wrap(FeedbackSheet.explain(message: '5+3 等于 8', onContinue: () {})));
    await tester.pumpAndSettle();
    expect(find.text('5+3 等于 8'), findsOneWidget);
    expect(be.played, isEmpty);
    expect(find.byKey(const Key('feedback-silent-hint')), findsOneWidget);
  });
}
