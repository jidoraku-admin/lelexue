// 网页版：浏览器自带的本机朗读（speechSynthesis），只朗读不录音。
import 'dart:async';
import 'dart:js_interop';

import 'package:shared/audio/audio_failure.dart';

import 'learn_speaker.dart';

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

class _WebSpeaker implements LearnSpeaker {
  @override
  bool get supported => _synth != null;

  Timer? _startWatch;

  @override
  void speak(String text) {
    final s = _synth;
    final what = '朗读「${text.length > 12 ? '${text.substring(0, 12)}…' : text}」';
    if (s == null) {
      AudioFailureReporter.report(what, '本机没有朗读能力');
      return;
    }
    _startWatch?.cancel();
    try {
      final syn = _Synth._(s)..cancel();
      var started = false;
      final u = _Utter(text)..lang = 'zh-CN';
      u.onstart = (() => started = true).toJS;
      late final Timer watch;
      u.onerror = ((JSAny? e) {
        // 被下一句或「停」打断时浏览器会给被打断的这一句报 interrupted / canceled，不是失败。
        String? code;
        try {
          code = e == null ? null : (e as _UtterErr).error?.toDart;
        } catch (_) {}
        if (code == 'interrupted' || code == 'canceled') return;
        watch.cancel(); // 只取消这一句自己的计时
        AudioFailureReporter.report(what, '浏览器朗读出错${code == null ? '' : '（$code）'}');
      }).toJS;
      syn.speak(u);
      // 没有中文语音时浏览器既不播也不报错：4 秒没开始就按失败提示。
      watch = _startWatch = Timer(const Duration(seconds: 4), () {
        if (!started) AudioFailureReporter.report(what, '4 秒内没有开始朗读');
      });
    } catch (e) {
      AudioFailureReporter.report(what, e);
    }
  }

  @override
  void stop() {
    _startWatch?.cancel();
    final s = _synth;
    if (s != null) _Synth._(s).cancel();
  }
}

LearnSpeaker createDeviceSpeaker() => _WebSpeaker();
