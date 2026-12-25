// 「学」页朗读喇叭（PH-IN-102）：设备朗读兜底，文字只交给本机朗读，不上传、不保存。
// 本机没有朗读能力的平台 [supported] 为 false，页面会提示，不假装在读。
import 'learn_speaker_stub.dart'
    if (dart.library.js_interop) 'learn_speaker_web.dart'
    as impl;

abstract class LearnSpeaker {
  bool get supported;
  void speak(String text);
  void stop();
}

LearnSpeaker createDeviceSpeaker() => impl.createDeviceSpeaker();
