/// 评分（S-82-a）：整卷、分知识点、评级、没掌握列表。依据 unit-exam.md 第 1、3 节。
library exam_scorer;

import 'exam_models.dart';

String _norm(String s) =>
    s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// 答案是否正确：多答案按集合比较，忽略首尾空白、大小写、重复空白。
bool isAnswerCorrect(ExamQuestion q, List<String> given) {
  final a = {for (final x in q.answers) _norm(x)};
  final g = {for (final x in given) _norm(x)}..remove('');
  return g.isNotEmpty && a.length == g.length && a.containsAll(g);
}

class ExamItemResult {
  const ExamItemResult({
    required this.question,
    required this.given,
    required this.correct,
    required this.points,
  });
  final ExamQuestion question;
  final List<String> given;
  final bool correct;
  final int points;
}

class ExamKpResult {
  const ExamKpResult({
    required this.kpId,
    required this.correct,
    required this.total,
    required this.mastered,
  });
  final String kpId;
  final int correct, total;
  final bool mastered;
  double get rate => total == 0 ? 0 : correct / total;
}

class ExamResult {
  const ExamResult({
    required this.score,
    required this.level,
    required this.items,
    required this.perKp,
  });
  final int score;
  final ExamLevel level;
  final List<ExamItemResult> items;
  final List<ExamKpResult> perKp;

  List<String> get unmasteredKpIds => [
        for (final k in perKp)
          if (!k.mastered) k.kpId,
      ];
  int get answered => items.where((i) => i.given.isNotEmpty).length;
}

ExamLevel levelOf(int score, ExamDefaults d) => score < d.passScore
    ? ExamLevel.again
    : (score < d.masterScore ? ExamLevel.pass : ExamLevel.mastered);

/// [answers]：题 id → 所选答案。没作答按错。
ExamResult scoreExam(
  ExamPaper paper,
  Map<String, List<String>> answers,
  ExamDefaults d,
) {
  var score = 0;
  final items = <ExamItemResult>[];
  final kpOrder = <String>[];
  final correct = <String, int>{}, total = <String, int>{};
  for (var i = 0; i < paper.questions.length; i++) {
    final q = paper.questions[i];
    final given = answers[q.id] ?? const <String>[];
    final ok = isAnswerCorrect(q, given);
    if (ok) score += paper.points[i];
    items.add(
      ExamItemResult(
        question: q,
        given: given,
        correct: ok,
        points: ok ? paper.points[i] : 0,
      ),
    );
    // 一题考到几个知识点，每个点各记一次结果（决定 0097）。
    for (final k in q.kpIds.toSet()) {
      if (!total.containsKey(k)) kpOrder.add(k);
      total[k] = (total[k] ?? 0) + 1;
      correct[k] = (correct[k] ?? 0) + (ok ? 1 : 0);
    }
  }
  final perKp = [
    for (final k in kpOrder)
      ExamKpResult(
        kpId: k,
        correct: correct[k]!,
        total: total[k]!,
        // 掌握线 = masterScore%（与间隔复习通过率一致）；用整数比较避免浮点误差。
        mastered: correct[k]! * 100 >= d.masterScore * total[k]!,
      ),
  ];
  return ExamResult(
    score: score,
    level: levelOf(score, d),
    items: items,
    perKp: perKp,
  );
}

/// 合成单元成绩：各部分分数取平均（四舍五入）。没考满所有部分返回 null，不给总成绩。
int? combinePartScores(List<int?> partScores) {
  if (partScores.isEmpty || partScores.contains(null)) return null;
  final sum = partScores.fold<int>(0, (a, b) => a + b!);
  return (sum / partScores.length).round();
}
