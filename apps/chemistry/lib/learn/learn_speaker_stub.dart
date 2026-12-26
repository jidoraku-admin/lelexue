import 'learn_speaker.dart';

class _NoSpeaker implements LearnSpeaker {
  @override
  bool get supported => false;
  @override
  void speak(String text) {}
  @override
  void stop() {}
}

LearnSpeaker createDeviceSpeaker() => _NoSpeaker();
