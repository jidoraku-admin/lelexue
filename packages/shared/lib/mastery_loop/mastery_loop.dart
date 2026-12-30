/// 每课掌握闭环（S-83-a，依据 docs/architecture/shared/mastery-loop.md、docs/planning/mastery-audit/standard.md）。
///
/// 纯逻辑：不读系统时钟、不读写存储、不读题库；各科只提供「同一知识点的题号列表」，其余共用。
/// 做两件事：
/// 1. M5 答错回讲解并换题：[MasteryRun.onWrong] 给出要回看的知识点和同点另一道没做过的题。
/// 2. M6 课末按知识点小结并登记间隔复习：[MasteryRun.summary]、[LessonSummary.reviewsToRegister]。
/// 不给星级（星级只来自 MasteryChanged），不扣血不惩罚（0043、不累七条）。
library mastery_loop;

import '../spaced_review/spaced_review.dart';
import '../widgets/settlement_panel.dart' show SettlementLearnedItem;

/// 各科提供：某知识点下全部可用题的题号（有序，含首轮题与备用题）。
typedef SamePointQuestions = List<String> Function(String knowledgePointId);

/// 一次作答。
class PointAnswer {
  const PointAnswer({
    required this.knowledgePointId,
    required this.questionId,
    required this.correct,
  });
  final String knowledgePointId;
  final String questionId;
  final bool correct;
}

/// 答错后的处理：回到讲该点的屏，并换该点另一道没做过的题。
class RetryDecision {
  const RetryDecision({
    required this.knowledgePointId,
    required this.nextQuestionId,
    required this.poolExhausted,
  });

  /// 要回看讲解的知识点（各科据此定位到讲该点的那一屏，不是课首屏）。
  final String knowledgePointId;

  /// 同点另一道没做过的题；备用题用完时为 null（此时只回看讲解，不要原题连续重做）。
  final String? nextQuestionId;

  /// 同点题已全部做过。出现它说明备用题池不够，应补题而不是重复出原题。
  final bool poolExhausted;
}

enum PointStatus {
  /// 作答次数不够判断，继续练（不算没掌握，也不算掌握）。
  notEnough,

  /// 答对率不到 [MasteryParams.passRate]，还需再练。
  needsPractice,

  /// 本课已掌握。
  mastered,
}

class MasteryParams {
  const MasteryParams({this.minAnswers = 3, this.passRate = 0.8, this.groupMinAnswers = 5});

  /// 判断前至少要有的作答次数（标准 v2：A 类点首轮至少 3 道不同题）。
  final int minAnswers;
  final double passRate;

  /// 并组的点：组内合计作答至少这么多次才判断（标准 v2 补充：5 次，分布在首轮、闯关和复习里）。
  final int groupMinAnswers;
}

class PointResult {
  const PointResult({
    required this.knowledgePointId,
    required this.answers,
    required this.correct,
    required this.status,
    this.memberIds = const [],
  });

  /// 单点时是知识点编码；并组时是组号（[memberIds] 非空）。
  final String knowledgePointId;

  /// 并组时组内各点的服务端编码（编码不变，只加分组）；单点为空。
  final List<String> memberIds;

  /// 登记复习、再来一组要用的服务端编码：单点是自己，并组是组内全部。
  List<String> get serviceIds => memberIds.isEmpty ? [knowledgePointId] : memberIds;

  final int answers;
  final int correct;
  final PointStatus status;
}

class LessonSummary {
  const LessonSummary({required this.points});
  final List<PointResult> points;

  List<String> get masteredIds => [
        for (final p in points)
          if (p.status == PointStatus.mastered) ...p.serviceIds
      ];

  /// 还需再练（含作答次数不够的），课末「再来一组」只出这些点。
  List<String> get needPracticeIds => [
        for (final p in points)
          if (p.status != PointStatus.mastered) ...p.serviceIds
      ];

  bool get allMastered => points.isNotEmpty && needPracticeIds.isEmpty;

  /// 已掌握的点登记间隔复习（已有记录不重置）。星级仍由数据平台判，这里只排复习日。
  Map<String, ReviewSchedule> reviewsToRegister({
    required SpacedReviewScheduler scheduler,
    required Map<String, ReviewSchedule> existing,
    required DateTime today,
  }) {
    final out = Map<String, ReviewSchedule>.of(existing);
    for (final id in masteredIds) {
      out[id] = scheduler.register(
        knowledgePointId: id,
        masteredOn: today,
        existing: existing[id],
      );
    }
    return out;
  }

  /// 转成结算页「本局学到」的条目；[nameOf] 由各科给知识点名称（并组时传入的是组号，给组名）。
  /// 文案不含内部编号，没掌握的写「还需再练」，不责备。
  List<SettlementLearnedItem> toLearnedItems(String Function(String id) nameOf) => [
        for (final p in points)
          SettlementLearnedItem(
            title: nameOf(p.knowledgePointId),
            explanation: switch (p.status) {
              PointStatus.mastered => '答对 ${p.correct}/${p.answers}，已掌握',
              PointStatus.needsPractice => '答对 ${p.correct}/${p.answers}，还需再练',
              PointStatus.notEnough => '做了 ${p.answers} 题，再练几题就能确认',
            },
          ),
      ];
}

/// 分层分组数据（各科每册一份 `docs/data/<科>-<册>-kp-tiers.json`，运行时副本放各科 assets）。
/// 格式：`{"subject":"chemistry","edition":"g9a","aware":["<了解类服务端码>"…],
/// "groups":{"g01":{"name":"组名","members":["<服务端码>"…]}}}`。编码一律是服务端码，不改。
class MasteryTiers {
  const MasteryTiers({this.aware = const {}, this.groups = const {}, this.groupNames = const {}});

  final Set<String> aware;
  final Map<String, List<String>> groups;
  final Map<String, String> groupNames;

  factory MasteryTiers.fromJson(Map<String, dynamic> j) {
    final g = (j['groups'] as Map<String, dynamic>? ?? {});
    return MasteryTiers(
      aware: {for (final x in (j['aware'] as List? ?? const [])) x as String},
      groups: {
        for (final e in g.entries)
          e.key: [for (final m in ((e.value as Map)['members'] as List)) m as String]
      },
      groupNames: {for (final e in g.entries) e.key: ((e.value as Map)['name'] ?? e.key) as String},
    );
  }

  /// 结算页用：组号给组名，其余用 [pointName]。
  String Function(String id) nameOf(String Function(String id) pointName) =>
      (id) => groupNames[id] ?? pointName(id);
}

/// 一课一局的追踪。
class MasteryRun {
  /// [groups]：并组（组号 → 组内各点编码）。总是一起考的细点可并成一组，组内合计作答够
  /// [MasteryParams.groupMinAnswers] 次、首答正确率达 [MasteryParams.passRate]，整组算掌握。
  /// [awareness]：了解类的点（史实、数据、阅读栏目）：学到并问到一次即算。
  /// [history]：之前几轮（首轮、闯关、复习）的作答，由各科从自己的存储带进来；组的 5 次可以分布在它们里。
  MasteryRun({
    this.params = const MasteryParams(),
    this.groups = const {},
    this.awareness = const {},
    Iterable<PointAnswer> history = const [],
  }) {
    _answers.addAll(history);
  }

  final MasteryParams params;
  final Map<String, List<String>> groups;
  final Set<String> awareness;
  final List<PointAnswer> _answers = [];

  /// 按分层分组数据建一局。
  factory MasteryRun.withTiers(
    MasteryTiers t, {
    MasteryParams params = const MasteryParams(),
    Iterable<PointAnswer> history = const [],
  }) =>
      MasteryRun(params: params, groups: t.groups, awareness: t.aware, history: history);

  List<PointAnswer> get answers => List.unmodifiable(_answers);

  /// 记一次作答。同题再次作答照记（答对率按次数算），但换题不会出现同题。
  void record(PointAnswer a) => _answers.add(a);

  Set<String> _seen(String kp) => {
        for (final a in _answers)
          if (a.knowledgePointId == kp) a.questionId
      };

  /// 答错后：记录并给出回看讲解的知识点与同点另一道没做过的题。
  /// 取题规则：同点题池里，排在刚答错那道之后、没做过的第一道；后面没有就从头找没做过的。
  RetryDecision onWrong({
    required String knowledgePointId,
    required String questionId,
    required SamePointQuestions pool,
  }) {
    record(PointAnswer(
        knowledgePointId: knowledgePointId, questionId: questionId, correct: false));
    return RetryDecision(
      knowledgePointId: knowledgePointId,
      nextQuestionId: nextUnseen(knowledgePointId, pool, after: questionId),
      poolExhausted: nextUnseen(knowledgePointId, pool, after: questionId) == null,
    );
  }

  /// 同点没做过的下一道题；[after] 给出时从它后面开始找，找不到再从头找。
  String? nextUnseen(String knowledgePointId, SamePointQuestions pool, {String? after}) {
    final all = pool(knowledgePointId);
    final seen = _seen(knowledgePointId);
    final start = after == null ? 0 : all.indexOf(after) + 1;
    for (var k = 0; k < all.length; k++) {
      final id = all[(start + k) % all.length];
      if (!seen.contains(id)) return id;
    }
    return null;
  }

  /// 并组的结果：组内合计作答次数 [MasteryParams.groupMinAnswers]，按「每道题第一次作答」算正确率。
  PointResult resultOfGroup(String groupId) {
    final members = groups[groupId]!;
    final mine = [
      for (final a in _answers)
        if (members.contains(a.knowledgePointId)) a
    ];
    final first = <String, bool>{};
    for (final a in mine) {
      first.putIfAbsent('${a.knowledgePointId}|${a.questionId}', () => a.correct);
    }
    final firstCorrect = first.values.where((c) => c).length;
    final PointStatus status;
    // 合计够次数，且组内每个点至少作答过 1 次，才判断整组。
    final allTouched = members.every((m) => mine.any((a) => a.knowledgePointId == m));
    if (mine.length < params.groupMinAnswers || !allTouched) {
      status = PointStatus.notEnough;
    } else if (firstCorrect / first.length >= params.passRate) {
      status = PointStatus.mastered;
    } else {
      status = PointStatus.needsPractice;
    }
    return PointResult(
        knowledgePointId: groupId,
        memberIds: members,
        answers: mine.length,
        correct: mine.where((a) => a.correct).length,
        status: status);
  }

  PointResult resultOf(String knowledgePointId) {
    if (groups.containsKey(knowledgePointId)) return resultOfGroup(knowledgePointId);
    final mine = [
      for (final a in _answers)
        if (a.knowledgePointId == knowledgePointId) a
    ];
    final correct = mine.where((a) => a.correct).length;
    final PointStatus status;
    if (awareness.contains(knowledgePointId)) {
      status = mine.isEmpty ? PointStatus.notEnough : PointStatus.mastered;
    } else if (mine.length < params.minAnswers) {
      status = PointStatus.notEnough;
    } else if (correct / mine.length >= params.passRate) {
      status = PointStatus.mastered;
    } else {
      status = PointStatus.needsPractice;
    }
    return PointResult(
        knowledgePointId: knowledgePointId,
        answers: mine.length,
        correct: correct,
        status: status);
  }

  /// 课末小结；[lessonPoints] 给出本课全部知识点（没做过的点也列出，状态为 notEnough）。
  /// 属于某个组的点合并成一条（只出一次）；[lessonPoints] 里也可直接写组号。
  LessonSummary summary(Iterable<String> lessonPoints) {
    final out = <PointResult>[];
    final done = <String>{};
    for (final kp in lessonPoints) {
      final g = groups.containsKey(kp)
          ? kp
          : groups.entries.where((e) => e.value.contains(kp)).map((e) => e.key).firstOrNull;
      if (g != null) {
        if (done.add(g)) out.add(resultOfGroup(g));
      } else {
        out.add(resultOf(kp));
      }
    }
    return LessonSummary(points: out);
  }

  /// 课末「再来一组」：只给还需再练的点，每点取同点没做过的题，至多 [perPoint] 道。
  Map<String, List<String>> nextGroup({
    required Iterable<String> lessonPoints,
    required SamePointQuestions pool,
    int perPoint = 2,
  }) {
    final out = <String, List<String>>{};
    for (final kp in summary(lessonPoints).needPracticeIds) {
      final all = pool(kp);
      final seen = _seen(kp);
      final fresh = [for (final q in all) if (!seen.contains(q)) q];
      out[kp] = fresh.take(perPoint).toList();
    }
    return out;
  }
}
