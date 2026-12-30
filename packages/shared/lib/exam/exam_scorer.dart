/// 评分：分值最大余数法、评级、分知识点得分（S-82-a）。
library exam_scorer;

import 'exam_question.dart';

/// 评级只用这三档；不排名、不比较。
enum ExamGrade {
  /// <60
  reinforce,

  /// 60–79
  pass,

  /// ≥80（与间隔复习 passRate 0.8 一致）
  mastered;

  static ExamGrade of(int score) {
    if (score >= 80) return mastered;
    if (score >= 60) return pass;
    return reinforce;
  }
}

/// 某知识点得分率低于此值算「没掌握」。
const double kExamMasteryRate = 0.8;

class ExamKpScore {
  const ExamKpScore({required this.kpId, required this.earned, required this.total});
  final String kpId;
  final int earned;
  final int total;
  double get rate => total == 0 ? 0 : earned / total;
  bool get mastered => rate >= kExamMasteryRate;
}

class ExamResult {
  const ExamResult({
    required this.score,
    required this.grade,
    required this.perKp,
    required this.correct,
  });

  final int score;
  final ExamGrade grade;

  /// 按首次出现顺序。
  final List<ExamKpScore> perKp;

  /// 题 id → 是否答对。
  final Map<String, bool> correct;

  List<String> get unmasteredKpIds => [
        for (final k in perKp)
          if (!k.mastered) k.kpId,
      ];
  List<String> get masteredKpIds => [
        for (final k in perKp)
          if (k.mastered) k.kpId,
      ];
  Map<String, double> get kpRates => {for (final k in perKp) k.kpId: k.rate};
}

class ExamScorer {
  const ExamScorer();

  /// 分值分配：总和恒为 [total]（默认 100），最大余数法；余数相同先到先得。
  /// [weights] 缺省每题等权。
  static List<int> allocatePoints(int count, {List<double>? weights, int total = 100}) {
    if (count <= 0) return const [];
    final w = weights ?? List<double>.filled(count, 1);
    assert(w.length == count);
    final sum = w.fold<double>(0, (a, b) => a + b);
    final base = <int>[];
    final rem = <double>[];
    for (final x in w) {
      final exact = total * x / sum;
      final f = exact.floor();
      base.add(f);
      rem.add(exact - f);
    }
    var left = total - base.fold<int>(0, (a, b) => a + b);
    final order = List<int>.generate(count, (i) => i)
      ..sort((a, b) {
        final c = rem[b].compareTo(rem[a]);
        return c != 0 ? c : a.compareTo(b);
      });
    for (var i = 0; left > 0; i = (i + 1) % count, left--) {
      base[order[i]]++;
    }
    return base;
  }

  /// 评分。[answers]：题 id → 学生答案（缺省或空为未答，记错）。
  ExamResult score(ExamPaper paper, Map<String, String?> answers) {
    final correct = <String, bool>{};
    final earned = <String, int>{};
    final total = <String, int>{};
    final order = <String>[];
    var score = 0;
    for (var i = 0; i < paper.questions.length; i++) {
      final q = paper.questions[i];
      final ok = q.isCorrect(answers[q.id]);
      correct[q.id] = ok;
      final p = paper.points[i];
      if (!total.containsKey(q.kpId)) order.add(q.kpId);
      total[q.kpId] = (total[q.kpId] ?? 0) + p;
      earned[q.kpId] = (earned[q.kpId] ?? 0) + (ok ? p : 0);
      if (ok) score += p;
    }
    return ExamResult(
      score: score,
      grade: ExamGrade.of(score),
      perKp: [for (final k in order) ExamKpScore(kpId: k, earned: earned[k]!, total: total[k]!)],
      correct: correct,
    );
  }
}
