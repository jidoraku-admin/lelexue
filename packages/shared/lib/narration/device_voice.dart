// 浏览器／设备自带朗读的最小接口（只朗读不录音，文字不上传）。
// 网页版用 speechSynthesis；其他平台没有，[supported] 为 false。
import 'device_voice_stub.dart'
    if (dart.library.js_interop) 'device_voice_web.dart'
    as impl;

abstract class DeviceVoice {
  /// 本机有没有朗读对象（不保证有中文语音，没出声由 [NarrationSpeaker] 的计时发现）。
  bool get supported;

  /// 开始读 [text]。真正开始发声时调 [onStart]；出错调 [onError]（被下一句打断不算错误）。
  void speak(
    String text, {
    required String lang,
    required void Function() onStart,
    required void Function(String? code) onError,
  });

  void stop();
}

DeviceVoice createDeviceVoice() => impl.createDeviceVoice();
