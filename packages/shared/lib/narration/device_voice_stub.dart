import 'device_voice.dart';

class _NoVoice implements DeviceVoice {
  @override
  bool get supported => false;
  @override
  void speak(
    String text, {
    required String lang,
    required void Function() onStart,
    required void Function(String? code) onError,
  }) {}
  @override
  void stop() {}
}

DeviceVoice createDeviceVoice() => _NoVoice();
