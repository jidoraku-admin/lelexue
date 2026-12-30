// 网页版：浏览器自带的本机朗读（speechSynthesis），只朗读不录音。
import 'dart:js_interop';

import 'package:shared/audio/audio_failure.dart';

import 'learn_speaker.dart';

@JS('speechSynthesis')
external JSObject? get _synth;

@JS('SpeechSynthesisUtterance')
extension type _Utter._(JSObject _) implements JSObject {
  external factory _Utter(String text);
  external set lang(String v);
  external set onerror(JSFunction? f);
}

/// speechSynthesis 的出错事件（SpeechSynthesisErrorEvent）。
extension type _ErrEvent._(JSObject _) implements JSObject {
  external String? get error;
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
    if (s == null) {
      AudioFailureReporter.report('朗读 ${_brief(text)}', '本机没有朗读能力');
      return;
    }
    try {
      final syn = _Synth._(s)..cancel();
      final u = _Utter(text)..lang = 'zh-CN';
      // 出错不再静默（MA-204）：换屏时我们自己 cancel 会触发 canceled/interrupted，不算失败。
      u.onerror = ((JSObject e) {
        final reason = _ErrEvent._(e).error;
        if (reason == 'canceled' || reason == 'interrupted') return;
        AudioFailureReporter.report('朗读 ${_brief(text)}', reason ?? '未知错误');
      }).toJS;
      syn.speak(u);
    } catch (e) {
      AudioFailureReporter.report('朗读 ${_brief(text)}', e);
    }
  }

  String _brief(String t) => t.length <= 12 ? t : '${t.substring(0, 12)}…';

  @override
  void stop() {
    final s = _synth;
    if (s != null) _Synth._(s).cancel();
  }
}

LearnSpeaker createDeviceSpeaker() => _WebSpeaker();
