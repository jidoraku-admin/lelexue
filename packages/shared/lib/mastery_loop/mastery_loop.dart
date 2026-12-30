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
  const MasteryParams({this.minAnswers = 3, this.passRate = 0.8});

  /// 判断前至少要有的作答次数（标准 v2：A 类点首轮至少 3 道不同题）。
  final int minAnswers;
  final double passRate;
}

class PointResult {
  const PointResult({
    required this.knowledgePointId,
    required this.answers,
    required this.correct,
    required this.status,
  });
  final String knowledgePointId;
  final int answers;
  final int correct;
  final PointStatus status;
}

class LessonSummary {
  const LessonSummary({required this.points});
  final List<PointResult> points;

  List<String> get masteredIds => [
        for (final p in points)
          if (p.status == PointStatus.mastered) p.knowledgePointId
      ];

  /// 还需再练（含作答次数不够的），课末「再来一组」只出这些点。
  List<String> get needPracticeIds => [
        for (final p in points)
          if (p.status != PointStatus.mastered) p.knowledgePointId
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

  /// 转成结算页「本局学到」的条目；[nameOf] 由各科给知识点名称。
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

/// 一课一局的追踪。
class MasteryRun {
  MasteryRun({this.params = const MasteryParams()});

  final MasteryParams params;
  final List<PointAnswer> _answers = [];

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

  PointResult resultOf(String knowledgePointId) {
    final mine = [
      for (final a in _answers)
        if (a.knowledgePointId == knowledgePointId) a
    ];
    final correct = mine.where((a) => a.correct).length;
    final PointStatus status;
    if (mine.length < params.minAnswers) {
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
  LessonSummary summary(Iterable<String> lessonPoints) =>
      LessonSummary(points: [for (final kp in lessonPoints) resultOf(kp)]);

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
