// 网页版：浏览器自带的本机朗读（speechSynthesis）。
import 'dart:js_interop';

import 'device_voice.dart';

@JS('speechSynthesis')
external JSObject? get _synth;

@JS('SpeechSynthesisUtterance')
extension type _Utter._(JSObject _) implements JSObject {
  external factory _Utter(String text);
  external set lang(String v);
  external set onstart(JSFunction? f);
  external set onerror(JSFunction? f);
}

extension type _UtterErr._(JSObject _) implements JSObject {
  external JSString? get error;
}

extension type _Synth._(JSObject _) implements JSObject {
  external void speak(JSObject u);
  external void cancel();
}

class _WebVoice implements DeviceVoice {
  @override
  bool get supported => _synth != null;

  @override
  void speak(
    String text, {
    required String lang,
    required void Function() onStart,
    required void Function(String? code) onError,
  }) {
    final s = _synth;
    if (s == null) {
      onError('no-speech-synthesis');
      return;
    }
    try {
      final syn = _Synth._(s)..cancel();
      final u = _Utter(text)..lang = lang;
      u.onstart = (() => onStart()).toJS;
      u.onerror = ((JSAny? e) {
        String? code;
        try {
          code = e == null ? null : (e as _UtterErr).error?.toDart;
        } catch (_) {}
        onError(code);
      }).toJS;
      syn.speak(u);
    } catch (e) {
      onError('$e');
    }
  }

  @override
  void stop() {
    final s = _synth;
    if (s != null) _Synth._(s).cancel();
  }
}

DeviceVoice createDeviceVoice() => _WebVoice();
