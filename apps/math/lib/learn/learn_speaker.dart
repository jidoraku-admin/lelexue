// 「学」页朗读喇叭（MA-130 起）：设备朗读兜底，文字只交给本机朗读，不上传、不保存。
import 'package:shared/narration/narration_speaker.dart';

abstract class LearnSpeaker {
  bool get supported;
  void speak(String text);
  void stop();
}

class _SharedLearnSpeaker implements LearnSpeaker {
  final NarrationSpeaker _s = NarrationSpeaker();
  @override
  bool get supported => _s.supported;
  @override
  void speak(String text) => _s.speak(text);
  @override
  void stop() => _s.stop();
}

LearnSpeaker createDeviceSpeaker() => _SharedLearnSpeaker();
