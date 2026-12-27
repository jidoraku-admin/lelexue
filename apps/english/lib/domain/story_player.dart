/// 故事播放器与双语字幕（WBS 6.5，EN-T-029，泳道英语-21）。
///
/// 依据：u1 分镜 §1：每段可跳过、可重看，不计分（R-1），段末不弹题；
/// 字幕中文在英文下方；玩家名由播放器替换（name 占位或 ___）。
/// 本文件只含纯逻辑，不产生分数、不写入进度。
library;

/// 一条字幕：英文台词与中文字幕，均可为空（无台词镜头）。
class SubtitleCue {
  const SubtitleCue({
    required this.shot,
    required this.duration,
    this.en = '',
    this.zh = '',
  });

  final String shot;
  final Duration duration;
  final String en;
  final String zh;

  bool get isSilent => en.isEmpty && zh.isEmpty;

  /// 把占位替换为玩家名；名字为空时用称呼代替（英文 friend、中文 小朋友），不把 {name} 原样露给孩子。
  SubtitleCue withPlayerName(String name) {
    final hasName = name.isNotEmpty;
    String sub(String s, String fallback) {
      final replaced = s.replaceAll('{name}', hasName ? name : fallback);
      return hasName ? replaced.replaceAll('___', name) : replaced;
    }

    return SubtitleCue(
      shot: shot,
      duration: duration,
      en: sub(en, 'friend'),
      zh: sub(zh, '小朋友'),
    );
  }
}

/// 一段故事（如分镜第 1 段）。
class StorySegment {
  const StorySegment({required this.title, required this.cues});
  final String title;
  final List<SubtitleCue> cues;

  Duration get total => cues.fold(Duration.zero, (a, c) => a + c.duration);
}

/// 播放状态机：按镜头推进，可跳过本段、可重看，不计分。
class StoryPlayer {
  StoryPlayer(this.segments, {this.playerName = ''})
    : assert(segments.isNotEmpty, '故事至少一段');

  final List<StorySegment> segments;
  final String playerName;

  int _segment = 0;
  int _cue = 0;
  bool _finished = false;
  final Set<int> _seen = {};

  int get segmentIndex => _segment;
  int get cueIndex => _cue;
  bool get isFinished => _finished;

  /// 已看过的段序号（只读，用于「重看」入口）。
  Set<int> get seenSegments => Set.unmodifiable(_seen);

  StorySegment get segment => segments[_segment];

  /// 当前字幕（已替换玩家名）；段内无镜头时返回 null。
  SubtitleCue? get currentCue {
    final cues = segment.cues;
    if (_cue >= cues.length) return null;
    return cues[_cue].withPlayerName(playerName);
  }

  /// 推进到下一镜；段末则进入下一段，全部结束后标记完成。
  void next() {
    if (_finished) return;
    if (_cue + 1 < segment.cues.length) {
      _cue++;
    } else {
      _endSegment();
    }
  }

  /// 跳过当前段（随时可用，不扣任何东西）。
  void skipSegment() {
    if (_finished) return;
    _endSegment();
  }

  /// 跳过整个故事。
  void skipAll() {
    for (var i = _segment; i < segments.length; i++) {
      _seen.add(i);
    }
    _finished = true;
  }

  /// 重看指定段（含已播完后重看）。
  void replaySegment(int index) {
    RangeError.checkValidIndex(index, segments);
    _segment = index;
    _cue = 0;
    _finished = false;
  }

  void _endSegment() {
    _seen.add(_segment);
    if (_segment + 1 < segments.length) {
      _segment++;
      _cue = 0;
    } else {
      _finished = true;
    }
  }

  /// 不计分（R-1）：恒为 0，且播放不触发段末题目。
  int get score => 0;
  bool get showsQuizAtSegmentEnd => false;
}
