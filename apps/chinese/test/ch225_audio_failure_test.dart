import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/char_voice.dart';
import 'package:shared/audio/audio_failure.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('单字读音播放失败不再静默：报告给 AudioFailureReporter', () async {
    AudioFailureReporter.resetForTest();
    CharVoice.enabled = true;
    await CharVoice().play('绒', pinyin: 'róng');
    CharVoice.enabled = false;
    expect(AudioFailureReporter.failures, isNotEmpty);
    expect(AudioFailureReporter.failures.first, contains('单字读音 绒'));
  });
}
