// 「学」页朗读喇叭（MA-130 起）：设备朗读兜底，文字只交给本机朗读，不上传、不保存。
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared/narration/asset_narration_clips.dart';
import 'package:shared/narration/narration_speaker.dart';

abstract class LearnSpeaker {
  bool get supported;
  void speak(String text);
  void stop();

  /// 进屏时调用：提前取这几段文字的配音（没有配音的不处理）。
  void prefetch(Iterable<String> texts);
}

class _SharedLearnSpeaker implements LearnSpeaker {
  // 先按文字指纹找打包的预先配音（assets/narration/math/），没有才用浏览器语音。
  final NarrationSpeaker _s = NarrationSpeaker(
    clips: AssetNarrationClips(
      subject: 'math',
      prefixes: const ['packages/lelexue_math/', ''],
      exists: bundleHasAsset,
      loadString: rootBundle.loadString,
      player: AudioplayersClipPlayer(),
    ),
  );
  @override
  bool get supported => _s.supported;
  @override
  void speak(String text) => _s.speak(text);
  @override
  void stop() => _s.stop();
  @override
  void prefetch(Iterable<String> texts) => _s.preload(texts);
}

LearnSpeaker createDeviceSpeaker() => _SharedLearnSpeaker();
