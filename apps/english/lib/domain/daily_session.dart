/// 每日段落编排（WBS 5.2，EN-T-023，泳道英语-17）。
///
/// 依据：features §5（英语段内：集结 → 故事 → 新学练习 → 复习 → 完成）、§6（故事不计分，
/// 观看完成后解锁新学，可重复观看）。
/// 纯逻辑，不读写存储、不读时钟；只决定「当天要走哪几段、现在在哪一段」，
/// 不产生分数，不改变学习进度（任务完成记录见 daily_plan.dart）。
library;

import 'daily_plan.dart';

/// 英语段内的段落，按顺序。
enum SessionPhase { gather, story, learn, review, complete }

/// 编排输入：当天哪些段有内容。
class SessionPlan {
  const SessionPlan({
    required this.hasStory,
    required this.hasLearn,
    required this.hasReview,
  });

  /// 本单元有故事可看。
  final bool hasStory;

  /// 当天有新学/练习任务。
  final bool hasLearn;

  /// 当天有复习任务。
  final bool hasReview;

  /// 当天实际要走的段，集结与完成固定存在；没有内容的段直接略去。
  List<SessionPhase> get phases => [
    SessionPhase.gather,
    if (hasStory) SessionPhase.story,
    if (hasLearn) SessionPhase.learn,
    if (hasReview) SessionPhase.review,
    SessionPhase.complete,
  ];
}

/// 按当天任务生成编排：练习归入新学练习段，复习单独成段。
SessionPlan planSession({
  required List<DailyTask> tasks,
  required bool storyAvailable,
}) {
  bool any(bool Function(DailyTaskKind) f) => tasks.any((t) => f(t.kind));
  return SessionPlan(
    hasStory: storyAvailable,
    hasLearn: any(
      (k) => k == DailyTaskKind.learn || k == DailyTaskKind.practice,
    ),
    hasReview: any((k) => k == DailyTaskKind.review),
  );
}

/// 段落状态机：只能向前推进；故事可跳过、不计分；新学在故事看完或跳过后才开放。
class DailySession {
  DailySession(this.plan) : _phases = plan.phases;

  final SessionPlan plan;
  final List<SessionPhase> _phases;
  int _index = 0;
  bool _storyDone = false;

  List<SessionPhase> get phases => List.unmodifiable(_phases);
  SessionPhase get current => _phases[_index];
  bool get isComplete => current == SessionPhase.complete;

  /// 故事已看完或已跳过（新学的解锁条件，features §6）；没有故事时恒为 true。
  bool get storyDone => !plan.hasStory || _storyDone;

  /// 某一段当前是否可进入：新学要等故事结束；其余段按顺序。
  bool isUnlocked(SessionPhase phase) {
    if (!_phases.contains(phase)) return false;
    if (phase == SessionPhase.learn) return storyDone;
    return true;
  }

  /// 内容段数（不含集结与完成），用于进度提示。
  int get contentPhaseCount => _phases
      .where((p) => p != SessionPhase.gather && p != SessionPhase.complete)
      .length;

  /// 故事看完或被跳过，两者等价，都不计分。
  void finishStory() {
    if (!plan.hasStory) return;
    _storyDone = true;
  }

  /// 进入下一段；下一段未解锁时不前进。返回是否前进。
  bool advance() {
    if (isComplete) return false;
    if (current == SessionPhase.story && !_storyDone) return false;
    if (!isUnlocked(_phases[_index + 1])) return false;
    _index++;
    return true;
  }

  /// 故事段内「跳过」：直接结束故事并进入下一段。
  bool skipStory() {
    if (current != SessionPhase.story) return false;
    finishStory();
    return advance();
  }

  /// 故事已结束后可回看，不改变其他段的进度。
  bool get canReplayStory => plan.hasStory && _storyDone;

  /// 故事段不计分（R-1）。
  int get storyScore => 0;
}
