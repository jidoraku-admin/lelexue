import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/vocab_card.dart';
import 'package:lelexue_english/ui/vocab_card_view.dart';
import 'package:material_ui/material_ui.dart';

const _card = VocabCard(
  en: 'hello',
  zh: '你好',
  example: 'Hello, Amy!',
  imageAsset: 'assets/art/words/hello.svg',
  audioAsset: 'assets/audio/hello.wav',
  slowAudioAsset: 'assets/audio/slow/hello.wav',
);

void main() {
  test('词汇卡四项齐全', () => expect(_card.isComplete, isTrue));

  testWidgets('卡片显示词、义、例句，喇叭回调音频', (tester) async {
    String? played;
    String? slowPlayed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VocabCardView(
            card: _card,
            onPlayAudio: (a) => played = a,
            onPlaySlow: (a) => slowPlayed = a,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('vc-en')), findsOneWidget);
    expect(find.byKey(const Key('vc-zh')), findsOneWidget);
    expect(find.byKey(const Key('vc-example')), findsOneWidget);
    expect(find.byKey(const Key('vc-image')), findsOneWidget);
    await tester.tap(find.byKey(const Key('vc-audio')));
    expect(played, _card.audioAsset);
    await tester.tap(find.byKey(const Key('vc-audio-slow')));
    expect(slowPlayed, _card.slowAudioAsset);
  });
}
