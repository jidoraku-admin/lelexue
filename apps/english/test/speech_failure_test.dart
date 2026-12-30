import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:shared/audio/audio_failure.dart';

/// 语音索引里没有的文本：不再静默，要记进失败日志（测试和线上都能抓到）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    (rootBundle as CachingAssetBundle).clear();
    AudioFailureReporter.resetForTest();
    SpeechPlayer.enabled = true;
  });
  tearDown(() => SpeechPlayer.enabled = false);

  test('索引里没有的文本会报告失败', () async {
    final p = SpeechPlayer();
    await p.speak('this text has no audio xyz');
    expect(AudioFailureReporter.failures, hasLength(1));
    expect(AudioFailureReporter.failures.single, contains('语音索引里没有'));
  });
}
