import 'package:audioplayers/audioplayers.dart';
import 'package:shared/audio/audio_failure.dart';

/// 播放一条语文语音，失败不再静默：抛错、或 4 秒内没开始播（Web 上 404 不抛错）都报告给
/// [AudioFailureReporter]（写 `[audio-fail]` 日志并提示学生）。
/// [file] 是不带包前缀的资源路径；hub 引用时先试包路径，再试独立运行的路径。
Future<void> playGuarded(AudioPlayer p, String what, String file) async {
  try {
    await p.stop();
    final started = p.onPlayerStateChanged
        .firstWhere(
          (s) => s == PlayerState.playing || s == PlayerState.completed,
        )
        .timeout(const Duration(seconds: 4));
    started.ignore();
    try {
      await p.play(AssetSource('packages/lelexue_chinese/$file'));
    } catch (_) {
      await p.play(AssetSource(file));
    }
    await started;
  } catch (e) {
    AudioFailureReporter.report('播放失败「$what」（$file）', e);
  }
}
