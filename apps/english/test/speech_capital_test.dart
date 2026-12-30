import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('句首大写的词（Nice、This）按小写读音找，不再弹「声音没放出来」', () async {
    final p = SpeechPlayer();
    expect(await p.hasAudio('nice'), isTrue);
    expect(await p.hasAudio('Nice'), isTrue);
    expect(await p.hasAudio('This'), isTrue);
    expect(await p.hasAudio('zzzz-not-a-word'), isFalse);
  });
}
