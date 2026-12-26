// 网页版：浏览器自带的本机朗读（speechSynthesis），只朗读不录音。
import 'dart:js_interop';

import 'learn_speaker.dart';

@JS('speechSynthesis')
external JSObject? get _synth;

@JS('SpeechSynthesisUtterance')
extension type _Utter._(JSObject _) implements JSObject {
  external factory _Utter(String text);
  external set lang(String v);
}

extension type _Synth._(JSObject _) implements JSObject {
  external void speak(JSObject u);
  external void cancel();
}

class _WebSpeaker implements LearnSpeaker {
  @override
  bool get supported => _synth != null;

  @override
  void speak(String text) {
    final s = _synth;
    if (s == null) return;
    final syn = _Synth._(s)..cancel();
    final u = _Utter(text)..lang = 'zh-CN';
    syn.speak(u);
  }

  @override
  void stop() {
    final s = _synth;
    if (s != null) _Synth._(s).cancel();
  }
}

LearnSpeaker createDeviceSpeaker() => _WebSpeaker();
