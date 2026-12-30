/// 学练闯三灯与「课完成」的统一判定（S-81-b）。
///
/// 现象来源：各科各写一套（英语学=任一步星>0、物理闯=整章 Boss、数学练=星≥1），
/// 导致课卡状态、单元计数、「本课完成」按钮三处口径不一致。
/// 本文件只给判定，不读存储；各科把自己的事实（谁完成了）传进来。
library lesson_lamps;

/// 三盏灯的事实输入。`has*` 表示这一盏灯在本课是否存在（如没有小测/闯关的课不显示）。
class LessonLampFacts {
  const LessonLampFacts({
    required this.learned,
    required this.practiced,
    required this.dared,
    this.hasLearn = true,
    this.hasPractice = true,
    this.hasDare = true,
  });

  final bool learned;
  final bool practiced;
  final bool dared;
  final bool hasLearn;
  final bool hasPractice;
  final bool hasDare;
}

/// 构建时 `--dart-define=LELEXUE_UNLOCK_ALL=true`（测试站）：不显示任何锁。
const bool lessonUnlockAllBuild = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');

/// 三盏灯的位置。
enum LessonLampSlot { learn, practice, dare }

/// 课状态：与 UnitTile 的 UnitStatus 一一对应，由调用方映射。
enum LessonLampStatus { notStarted, inProgress, done }

/// 判定结果。
class LessonLampState {
  const LessonLampState._(
    this.learn,
    this.practice,
    this.dare,
    this._applicable,
  );

  /// 灯是否亮（不存在的灯恒为 false，不参与完成判定）。
  final bool learn;
  final bool practice;
  final bool dare;
  final List<bool> _applicable;

  /// 三盏灯各自是否存在，顺序 [学, 练, 闯]；传给 UnitTile.lightsApplicable / LessonPhaseStrip.hiddenSlots 用。
  List<bool> get applicableFlags => List.unmodifiable(_applicable);

  /// 本课没有「闯」（学科声明 hasDare=false）时为 false：闯灯、闯页签、闯的锁整个不出现。
  bool get dareApplicable => _applicable[2];

  /// 不存在的环节序号（0 学、1 练、2 闯）。
  Set<int> get hiddenSlots => {
    for (var i = 0; i < 3; i++)
      if (!_applicable[i]) i,
  };

  /// 传给 UnitTile.lights 的 [学, 练, 闯]。
  List<bool> get lights => [learn, practice, dare];

  /// 存在的灯数。
  int get applicableCount => _applicable.where((a) => a).length;

  /// 存在的灯是否全亮。没有任何灯的课不算完成。
  bool get allDone =>
      applicableCount > 0 && _isLit(0) && _isLit(1) && _isLit(2);

  /// 这一盏灯在本课是否存在。
  bool applicableFor(LessonLampSlot slot) => _applicable[slot.index];

  bool _isLit(int i) => !_applicable[i] || lights[i];

  /// 课卡状态、单元「学了 N/M 课」、「本课完成」按钮都应只用这一个口径。
  LessonLampStatus get status {
    if (allDone) return LessonLampStatus.done;
    if (learn || practice || dare) return LessonLampStatus.inProgress;
    return LessonLampStatus.notStarted;
  }
}

/// 统一判定。灯只由各自的事实点亮：不从别的灯推断（练不会点亮学），
/// 也不把「整章 Boss」之类更粗粒度的事实算到每一课上（由调用方传本课的 dared）。
LessonLampState judgeLessonLamps(LessonLampFacts f) => LessonLampState._(
  f.hasLearn && f.learned,
  f.hasPractice && f.practiced,
  f.hasDare && f.dared,
  [f.hasLearn, f.hasPractice, f.hasDare],
);

/// 单元内已完成的课数（「学了 N/M 课」的 N）。
int countDoneLessons(Iterable<LessonLampState> lessons) =>
    lessons.where((l) => l.allDone).length;

/// 服务端 mastery/events 接受的知识点 id 格式（与 KnowledgePointId.java 一致）。
final RegExp serverKnowledgePointIdPattern = RegExp(
  r'^([a-z]+)\.g(\d{1,2})\.v([12])\.u(\d{2})\.k(\d{3})$',
);

/// 上传前自检：不合格的 id 服务端必回 400，重试无意义，应丢弃并记本地日志而不是留在队列里重发。
bool isServerAcceptableKnowledgePointId(String id) =>
    serverKnowledgePointIdPattern.hasMatch(id);

/// 「练」是否解锁：学过即开（未学的课练习关着）。[unlockAll] 为家长/调试全开。
bool practiceUnlocked(LessonLampState s, {bool unlockAll = false}) =>
    unlockAll || s.learn || !s.applicableFor(LessonLampSlot.learn);

/// 「闯」是否解锁：练已亮（或本课没有练）。[unlockAll] 同上。
bool dareUnlocked(LessonLampState s, {bool unlockAll = false}) =>
    unlockAll || s.practice || !s.applicableFor(LessonLampSlot.practice);

/// 点了未解锁的「练/闯」时的提示，说明还差什么；已解锁返回 null。
/// 例：「先学一学这一课，练习就开了」「再把练习拿到 1 星，闯关就开了」。
String? lampLockHint(
  LessonLampState s, {
  required LessonLampSlot tapping,
  bool unlockAll = false,
}) {
  switch (tapping) {
    case LessonLampSlot.learn:
      return null;
    case LessonLampSlot.practice:
      return practiceUnlocked(s, unlockAll: unlockAll) ? null : '先学一学这一课，练习就开了';
    case LessonLampSlot.dare:
      if (dareUnlocked(s, unlockAll: unlockAll)) return null;
      return practiceUnlocked(s) ? '再把练习拿到 1 星，闯关就开了' : '先学一学，再练习，闯关就开了';
  }
}
