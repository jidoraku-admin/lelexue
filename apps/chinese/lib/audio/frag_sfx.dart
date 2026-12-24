// CH-138：碎片拼词音效。播放失败（无插件、静音、缺文件）一律静默，不影响答题。
import 'package:audioplayers/audioplayers.dart';

import '../domain/fragment_word_session.dart';

/// 碎片拼词的三种音效：点碎片、拼成词、退回。
enum FragSfx { pick, struck, bounce }

const Map<FragSfx, String> kFragSfxAssets = {
  FragSfx.pick: 'assets/audio/frag_pick.wav',
  FragSfx.struck: 'assets/audio/frag_struck.wav',
  FragSfx.bounce: 'assets/audio/frag_bounce.wav',
};

/// 点一下之后放哪个音效；被忽略的点击不出声。
FragSfx? fragSfxFor(FragmentOutcome o) => switch (o) {
  FragmentOutcome.picked => FragSfx.pick,
  FragmentOutcome.struck => FragSfx.struck,
  FragmentOutcome.bounced => FragSfx.bounce,
  FragmentOutcome.ignored => null,
};

class FragSfxPlayer {
  /// 测试环境没有音频插件时可关闭。
  static bool enabled = true;

  AudioPlayer? _player;

  Future<void> play(FragSfx cue) async {
    if (!enabled) return;
    final file = kFragSfxAssets[cue]!;
    try {
      final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
      await p.stop();
      try {
        await p.play(AssetSource('packages/lelexue_chinese/$file'));
      } catch (_) {
        await p.play(AssetSource(file));
      }
    } catch (_) {}
  }

  void dispose() => _player?.dispose();
}
