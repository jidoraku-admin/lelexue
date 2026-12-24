import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/widgets/widgets.dart';

class _Fake implements FeedbackSoundBackend {
  final played = <Uint8List>[];
  @override
  Future<void> playWav(Uint8List wav) async => played.add(wav);
}

Widget _wrap(Widget c) => MaterialApp(home: Scaffold(body: Center(child: c)));

void main() {
  test('合成音是合法 WAV，音量为 0 时全静', () {
    for (final t in FeedbackTone.values) {
      final w = synthesizeTone(t);
      expect(String.fromCharCodes(w.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(w.sublist(8, 12)), 'WAVE');
      expect(w.length, greaterThan(2000));
    }
    final z = synthesizeTone(FeedbackTone.correct, volume: 0);
    expect(z.sublist(44).every((b) => b == 0), isTrue);
  });

  testWidgets('答对：对勾与发声，无静音标', (tester) async {
    final be = _Fake();
    final s = FeedbackSound(settings: FeedbackSettings(), backend: be);
    await tester.pumpWidget(_wrap(AnswerFeedback(correct: true, sound: s)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(be.played.length, 1);
    expect(find.byKey(const Key('feedback-silent-hint')), findsNothing);
  });

  testWidgets('答错：说明原因；静音时不发声且有可见替代', (tester) async {
    final be = _Fake();
    final s =
        FeedbackSound(settings: FeedbackSettings(muted: true), backend: be);
    await tester
        .pumpWidget(_wrap(AnswerFeedback(correct: false, why: '5+3 等于 8', sound: s)));
    await tester.pumpAndSettle();
    expect(find.text('5+3 等于 8'), findsOneWidget);
    expect(be.played, isEmpty);
    expect(find.byKey(const Key('feedback-silent-hint')), findsOneWidget);
  });

  testWidgets('无后端也不报错并显示替代', (tester) async {
    await tester.pumpWidget(_wrap(const AnswerFeedback(correct: true)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedback-silent-hint')), findsOneWidget);
  });

  testWidgets('不传 sound 时使用进程级默认实例', (tester) async {
    final be = _Fake();
    FeedbackSound.instance =
        FeedbackSound(settings: FeedbackSettings(), backend: be);
    addTearDown(() => FeedbackSound.instance = null);
    await tester.pumpWidget(_wrap(const AnswerFeedback(correct: false)));
    await tester.pumpAndSettle();
    expect(be.played.length, 1);
    expect(find.byKey(const Key('feedback-silent-hint')), findsNothing);
  });
}
