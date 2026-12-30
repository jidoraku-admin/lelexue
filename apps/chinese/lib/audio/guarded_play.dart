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
    } catch (e1) {
      // 先试包路径失败才换独立运行的路径；两条都失败时日志要写出两条路径和第一条的错误，
      // 否则只看到第二条（/assets/assets/…）的 404，会误以为是路径没加包前缀（CH-260）。
      try {
        await p.play(AssetSource(file));
      } catch (e2) {
        throw StateError(
          '包路径 packages/lelexue_chinese/$file 失败：$e1；独立路径 $file 失败：$e2',
        );
      }
    }
    await started;
  } catch (e) {
    AudioFailureReporter.report('播放失败「$what」（$file）', e);
  }
}
