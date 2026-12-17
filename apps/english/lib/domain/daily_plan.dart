// 每日学习计划（features §5）：当天任务、未完成顺延、每周学习天数与周徽章。
//
// 纯逻辑，不读写存储，不读系统时钟；日期只看日历日（同一天内多次调用结果一致）。
// 本批次范围：英语段只含「集结 → 据点与复习」。预习动画故事属于第二批（features §6），不在本批次内。
// 数值来源：features §5 时长表（学段 15 / 20 / 25 分钟，项目总监中事决定）、§5 周徽章（每周 5 天以上）。
// 本文件不决定学习进度前进；进度由学习进程本身推进，这里只记录当天任务是否完成。

/// 学段，决定英语段时长。
enum SchoolStage { primary, junior, senior }

/// 英语段时长（分钟）。小学改为一组约 5 分钟（0081、english-learn-first-design §5），
/// 完成一组即算当天完成，继续再做算加练；初中 20、高中 25 口径不动（features §5）。
int englishSegmentMinutes(SchoolStage stage) => switch (stage) {
  SchoolStage.primary => 5,
  SchoolStage.junior => 20,
  SchoolStage.senior => 25,
};

/// 英语段内集结时长（分钟），features §5。
const int dailyPlanGatherMinutes = 1;

/// 每周学习达到此天数，显示周徽章（只是鼓励，不与奖励挂钩）。
const int weeklyStudyBadgeDays = 5;

/// 任务类型。本批次没有预习（动画故事）。
enum DailyTaskKind { learn, practice, review }

/// 一条每日任务。[id] 在同一单元内唯一，用于判断是否已完成。
class DailyTask {
  const DailyTask({required this.id, required this.kind});

  final String id;
  final DailyTaskKind kind;

  @override
  bool operator ==(Object other) =>
      other is DailyTask && other.id == id && other.kind == kind;

  @override
  int get hashCode => Object.hash(id, kind);
}

/// 英语段的时间分配：集结 1 分钟，其余时间给据点与复习段。
class EnglishSegmentTime {
  const EnglishSegmentTime._(this.stage, this.totalMinutes);

  factory EnglishSegmentTime.forStage(SchoolStage stage) =>
      EnglishSegmentTime._(stage, englishSegmentMinutes(stage));

  final SchoolStage stage;

  /// 英语段总时长（分钟）。
  final int totalMinutes;

  int get gatherMinutes => dailyPlanGatherMinutes;

  /// 据点与复习段合计时长（余下时间）。
  int get outpostAndReviewMinutes => totalMinutes - dailyPlanGatherMinutes;
}

/// 某一天的计划记录：当天任务与已完成的任务编号。
class DailyPlanDay {
  DailyPlanDay({
    required DateTime day,
    required List<DailyTask> tasks,
    Set<String> doneIds = const <String>{},
  }) : day = _dayOf(day),
       tasks = List.unmodifiable(_uniqueById(tasks)),
       doneIds = Set.unmodifiable({...doneIds});

  /// 当天（只含年月日）。
  final DateTime day;

  /// 当天全部任务（含顺延来的未完成任务），按计划顺序，编号不重复。
  final List<DailyTask> tasks;

  /// 已完成任务的编号。
  final Set<String> doneIds;

  /// 当天任务全部完成。没有任务的一天视为未完成（不产生「完成」记录）。
  bool get complete => tasks.isNotEmpty && tasks.every(isDone);

  bool isDone(DailyTask task) => doneIds.contains(task.id);

  /// 未完成的任务，明天顺延。
  List<DailyTask> get unfinished => [
    for (final t in tasks)
      if (!isDone(t)) t,
  ];

  /// 标记一项任务完成。编号不在当天任务中时抛出异常。
  DailyPlanDay markDone(String taskId) {
    if (!tasks.any((t) => t.id == taskId)) {
      throw ArgumentError.value(taskId, 'taskId', '任务不在当天计划中');
    }
    return DailyPlanDay(day: day, tasks: tasks, doneIds: {...doneIds, taskId});
  }

  Map<String, dynamic> toJson() => {
    'day': _key(day),
    'tasks': [
      for (final t in tasks) {'id': t.id, 'kind': t.kind.name},
    ],
    'done': doneIds.toList()..sort(),
  };

  factory DailyPlanDay.fromJson(Map<String, dynamic> json) => DailyPlanDay(
    day: DateTime.parse(json['day'] as String),
    tasks: [
      for (final raw in json['tasks'] as List<dynamic>)
        DailyTask(
          id: (raw as Map<String, dynamic>)['id'] as String,
          kind: DailyTaskKind.values.byName(raw['kind'] as String),
        ),
    ],
    doneIds: {for (final id in json['done'] as List<dynamic>) id as String},
  );
}

/// 生成某一天的计划：先放顺延来的未完成任务，再放今天的新任务；编号重复的只保留一次。
///
/// [ledger] 中最近一个早于 [today] 的记录，它的未完成任务顺延到今天，不扣分、不提示落后。
/// [newTasks] 为今天新增的任务（例如当天要学的新知识点、练习与复习）。
DailyPlanDay planDay({
  required DateTime today,
  required List<DailyTask> newTasks,
  required DailyPlanLedger ledger,
}) {
  final day = _dayOf(today);
  final previous = ledger.latestBefore(day);
  final carried = previous?.unfinished ?? const <DailyTask>[];
  return DailyPlanDay(day: day, tasks: [...carried, ...newTasks]);
}

/// 每日计划的历史记录（按日历日）。纯数据，可序列化。
class DailyPlanLedger {
  DailyPlanLedger([Map<DateTime, DailyPlanDay>? days])
    : _days = Map.unmodifiable({
        for (final e in (days ?? const <DateTime, DailyPlanDay>{}).entries)
          _dayOf(e.key): e.value,
      });

  final Map<DateTime, DailyPlanDay> _days;

  DailyPlanDay? dayRecord(DateTime day) => _days[_dayOf(day)];

  /// 最近一个早于 [today] 的记录；没有则返回 null。
  DailyPlanDay? latestBefore(DateTime today) {
    final d = _dayOf(today);
    DailyPlanDay? best;
    for (final entry in _days.entries) {
      if (!entry.key.isBefore(d)) continue;
      if (best == null || entry.key.isAfter(best.day)) best = entry.value;
    }
    return best;
  }

  /// 写入（或覆盖）某一天的记录，返回新的账本。
  DailyPlanLedger withDay(DailyPlanDay record) =>
      DailyPlanLedger({..._days, record.day: record});

  /// 已完成计划的日子（只含完成当天全部任务的记录）。
  Set<DateTime> get completedDays => {
    for (final e in _days.entries)
      if (e.value.complete) e.key,
  };

  /// [anyDay] 所在自然周（周一至周日）内完成计划的天数，用于周徽章。
  int weeklyStudyDays(DateTime anyDay) {
    final start = _mondayOf(_dayOf(anyDay));
    final end = _addDays(start, 7);
    return completedDays
        .where((d) => !d.isBefore(start) && d.isBefore(end))
        .length;
  }

  /// [anyDay] 所在周是否达到周徽章门槛（每周学习 5 天以上）。
  bool weeklyBadge(DateTime anyDay) =>
      weeklyStudyDays(anyDay) >= weeklyStudyBadgeDays;

  Map<String, dynamic> toJson() => {
    'days': [for (final d in _days.values) d.toJson()],
  };

  factory DailyPlanLedger.fromJson(Map<String, dynamic> json) {
    final list = (json['days'] as List<dynamic>? ?? const []);
    final records = [
      for (final raw in list)
        DailyPlanDay.fromJson(raw as Map<String, dynamic>),
    ];
    return DailyPlanLedger({for (final r in records) r.day: r});
  }
}

DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

// 用日历字段相加，避免 Duration 在夏令时切换日跨过 0 点。
DateTime _addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

DateTime _mondayOf(DateTime day) =>
    _addDays(day, DateTime.monday - day.weekday);

String _key(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

List<DailyTask> _uniqueById(List<DailyTask> tasks) {
  final seen = <String>{};
  return [
    for (final t in tasks)
      if (seen.add(t.id)) t,
  ];
}
