// 「学」页朗读（数学、物理、化学共用）。
//
// 现在：交给设备朗读；开始后 [startTimeout]（默认 4 秒）内没出声、或浏览器报错，
// 都走 AudioFailureReporter 给学生一句提示，不再没反应。
// 预先配音（指纹对应的打包音频）接在 [clips]：有就先播，播不了才退回设备朗读。
import 'dart:async';

import 'package:shared/audio/audio_failure.dart';

import 'device_voice.dart';

/// 预先配音的播放口（按文字指纹找打包音频）。返回 true 表示已经开始播放；
/// false 表示没有这条配音，由设备朗读接手。
abstract class NarrationClips {
  Future<bool> play(String text);
  Future<void> stop();
}

class NarrationSpeaker {
  NarrationSpeaker({
    DeviceVoice? voice,
    this.clips,
    this.lang = 'zh-CN',
    this.startTimeout = const Duration(seconds: 4),
  }) : _voice = voice ?? createDeviceVoice();

  final DeviceVoice _voice;
  final NarrationClips? clips;
  final String lang;
  final Duration startTimeout;
  Timer? _watch;
  int _seq = 0;

  /// 有配音或设备有朗读对象时为 true；都没有时页面要提示，不假装在读。
  bool get supported => clips != null || _voice.supported;

  static String _label(String text) =>
      '朗读「${text.length > 12 ? '${text.substring(0, 12)}…' : text}」';

  void speak(String text) {
    final mine = ++_seq;
    _watch?.cancel();
    final c = clips;
    if (c == null) {
      _device(text, mine);
      return;
    }
    c.play(text).then((played) {
      if (mine != _seq) return;
      if (!played) _device(text, mine);
    }, onError: (Object e) {
      if (mine != _seq) return;
      _device(text, mine);
    });
  }

  void _device(String text, int mine) {
    final what = _label(text);
    if (!_voice.supported) {
      AudioFailureReporter.report(what, '本机没有朗读能力');
      return;
    }
    var started = false;
    _voice.speak(
      text,
      lang: lang,
      onStart: () => started = true,
      onError: (code) {
        // 被下一句或「停」打断时被打断的那句会报 interrupted / canceled，不是失败。
        if (code == 'interrupted' || code == 'canceled') return;
        if (mine != _seq) return;
        _watch?.cancel();
        AudioFailureReporter.report(
          what,
          '朗读出错${code == null ? '' : '（$code）'}',
        );
      },
    );
    // 没有可用语音（例如谷歌在线语音在国内连不上）时浏览器既不播也不报错：到点没开始就提示。
    _watch = Timer(startTimeout, () {
      if (mine == _seq && !started) {
        AudioFailureReporter.report(what, '${startTimeout.inSeconds} 秒内没有开始朗读');
      }
    });
  }

  void stop() {
    _seq++;
    _watch?.cancel();
    clips?.stop();
    _voice.stop();
  }
}
