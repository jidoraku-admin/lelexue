/// 听力播放控制（WBS 9.6，英语-47）。
///
/// 依据 docs/product/english-features.md §8：语速可调（慢、中、正常），
/// 播放次数可设，默认 2 次（与考试一致）。本文件只管次数与语速状态，不碰音频插件。
library;

enum ListeningSpeed {
  slow(0.7),
  medium(0.85),
  normal(1.0);

  const ListeningSpeed(this.rate);

  /// 传给播放器的倍速。
  final double rate;
}

const int defaultPlayLimit = 2;
const int maxPlayLimit = 5;

class ListeningPlayer {
  ListeningPlayer({
    int playLimit = defaultPlayLimit,
    this.speed = ListeningSpeed.normal,
  }) : playLimit = playLimit.clamp(1, maxPlayLimit);

  /// 每题允许的播放次数，范围 1–5。
  final int playLimit;
  ListeningSpeed speed;
  int _played = 0;

  int get played => _played;
  int get remaining => playLimit - _played;
  bool get canPlay => remaining > 0;

  /// 开始一次播放；次数用完返回 false，不计数。
  bool tryPlay() {
    if (!canPlay) return false;
    _played++;
    return true;
  }

  /// 换题时重置次数，语速保持学生的选择。
  void resetForNextQuestion() => _played = 0;
}
