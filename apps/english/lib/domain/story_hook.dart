/// 故事断点与悬念（WBS 4.4，EN-T-021，泳道英语-101）。
///
/// 依据：game-design §5.4：故事在关键处停下，小乐说"这下只能靠你了"；
/// 玩家用对语言后故事继续；每集结尾留一个小悬念。
/// user-attraction：悬念在下一次打开时才揭晓。
/// 本文件只含纯逻辑：不计分、不写掌握度、不引入新词（分镜 5-5 备注）。
library;

/// 断点所处阶段。
enum StoryHookPhase {
  /// 故事尚未播到断点。
  notReached,

  /// 已停在断点，等待玩家去练习。
  waiting,

  /// 玩家已完成对应练习，故事可以继续。
  unlocked,

  /// 本集已播完，悬念已留下，等待下次打开揭晓。
  teased,

  /// 悬念已在后续打开时揭晓。
  revealed,
}

/// 一集的断点与悬念配置。
class StoryHook {
  const StoryHook({
    required this.episode,
    required this.breakSegment,
    required this.breakLineEn,
    required this.breakLineZh,
    required this.teaserZh,
  }) : assert(breakSegment >= 0);

  final int episode;

  /// 断点所在段序号（播完该段后停下）。
  final int breakSegment;
  final String breakLineEn;
  final String breakLineZh;

  /// 本集结尾悬念字幕（只做剪影，不含新词）。
  final String teaserZh;

  /// 第 1 集（Unit 1）：三个圆孔集齐前门不开，断点落在第 3 段末。
  static const unit1 = StoryHook(
    episode: 1,
    breakSegment: 2,
    breakLineEn: "It's up to you!",
    breakLineZh: '这下只能靠你了！',
    teaserZh: '明天，书包里会有什么？',
  );
}

/// 断点状态机（只存阶段，不含个人信息）。
class StoryHookState {
  StoryHookState(this.hook, [this._phase = StoryHookPhase.notReached]);

  final StoryHook hook;
  StoryHookPhase _phase;

  StoryHookPhase get phase => _phase;

  /// 故事播完一段后调用；播完断点段时停下。已跳过也同样停在断点。
  /// 返回 true 表示此刻应暂停故事并显示断点。
  bool onSegmentEnd(int segmentIndex) {
    if (_phase == StoryHookPhase.notReached &&
        segmentIndex >= hook.breakSegment) {
      _phase = StoryHookPhase.waiting;
      return true;
    }
    return false;
  }

  /// 断点期间，故事不得继续播放后续段。
  bool get blocksStory => _phase == StoryHookPhase.waiting;

  /// 玩家完成断点对应练习（首个据点完成）后解锁；仅在等待中有效。
  void onPracticeDone() {
    if (_phase == StoryHookPhase.waiting) _phase = StoryHookPhase.unlocked;
  }

  /// 整集播完：留下悬念。
  void onEpisodeEnd() {
    if (_phase == StoryHookPhase.unlocked) _phase = StoryHookPhase.teased;
  }

  /// 下一次打开：若悬念已留下则揭晓，返回要显示的悬念字幕，否则 null。
  String? onNextOpen() {
    if (_phase != StoryHookPhase.teased) return null;
    _phase = StoryHookPhase.revealed;
    return hook.teaserZh;
  }

  /// 断点期间给玩家的提示（小乐的话）。其他阶段无提示。
  String? get prompt => _phase == StoryHookPhase.waiting
      ? '${hook.breakLineEn} ${hook.breakLineZh}'
      : null;

  /// 不计分、不写掌握度（R-1）。
  int get score => 0;
}
