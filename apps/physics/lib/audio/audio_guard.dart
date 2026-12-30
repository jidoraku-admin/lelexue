// 播放失败不再静默（共通 #8685）：抛错、或 4 秒内没开始播放（Web 上遇 404 不抛错）都上报给
// AudioFailureReporter：写 [audio-fail] 日志并给学生一句提示。
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:shared/audio/audio_failure.dart';

/// [start] 开始播放；[states] 是播放器的状态流；[what] 写清是哪条声音。
Future<void> guardedPlay({
  required String what,
  required Future<void> Function() start,
  required Stream<PlayerState> states,
  Duration timeout = const Duration(seconds: 4),
}) async {
  var started = false;
  final sub = states.listen((s) {
    if (s == PlayerState.playing) started = true;
  });
  try {
    await start();
  } catch (e) {
    await sub.cancel();
    AudioFailureReporter.report(what, e);
    return;
  }
  Timer(timeout, () {
    sub.cancel();
    if (!started) {
      AudioFailureReporter.report(
        what,
        '没有按时开始播放（超过 ${timeout.inMilliseconds} 毫秒）',
      );
    }
  });
}
