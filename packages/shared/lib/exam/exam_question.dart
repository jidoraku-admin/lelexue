/// 考试题、题库与试卷（S-82-a）。学科适配器把自己的题模型转成 [ExamQuestion]。
library exam_question;

/// 只放能自动判分的题型（unit-exam.md 第 4 节）。
enum ExamQuestionType { choice, judge, fill, sort, match }

/// 一道考试题。
class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.kpId,
    required this.type,
    required this.prompt,
    required this.acceptedAnswers,
    this.options = const [],
    this.explanation = '',
    this.payload = const {},
  });

  final String id;
  final String kpId;
  final ExamQuestionType type;
  final String prompt;

  /// 选择、判断、排序、配对的选项（填空可空）。
  final List<String> options;

  /// 标准答案（可有多个等价写法）；排序、配对用学科约定的规范串。
  final List<String> acceptedAnswers;

  /// 题库已有解析，不现场调用 AI。
  final String explanation;

  /// 学科特殊题型由 builder 读取，共通不解释。
  final Map<String, Object?> payload;

  static String normalize(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  /// 答案核对：与任一标准答案规范化后相等。未作答恒为错。
  bool isCorrect(String? given) {
    if (given == null || given.trim().isEmpty) return false;
    final g = normalize(given);
    return acceptedAnswers.any((a) => normalize(a) == g);
  }
}

/// 学科适配器提供的题库。
class ExamBank {
  ExamBank({
    required this.questions,
    Set<String>? priorityIds,
    this.practicedIds = const {},
    this.priorityShare = 0.3,
  }) : _explicitPriority = priorityIds;

  final List<ExamQuestion> questions;

  /// 该学生平时练习做过的题 id；组卷时尽量避开。
  final Set<String> practicedIds;

  /// 无显式覆盖时，按 id 稳定哈希划出的优先池比例。
  final double priorityShare;
  final Set<String>? _explicitPriority;

  List<ExamQuestion> forKp(String kpId) => [
        for (final q in questions)
          if (q.kpId == kpId) q,
      ];

  /// 是否在考试优先池：显式覆盖优先，否则 id 稳定哈希 < [priorityShare]。
  bool isPriority(String questionId) {
    final e = _explicitPriority;
    if (e != null) return e.contains(questionId);
    return stableHash(questionId) % 1000 < (priorityShare * 1000).round();
  }

  /// FNV-1a 32 位，跨平台稳定（不用 String.hashCode）。
  static int stableHash(String s) {
    var h = 0x811C9DC5;
    for (final c in s.codeUnits) {
      h ^= c;
      // 等价于 h * 0x01000193 mod 2^32，拆开写避免 Web 上超过 2^53。
      h = (h * 0x193 + ((h & 0xFF) << 24)) & 0xFFFFFFFF;
    }
    return h;
  }
}

/// 一份试卷。
class ExamPaper {
  const ExamPaper({
    required this.examId,
    required this.seed,
    required this.questions,
    required this.points,
    required this.priorityCount,
  });

  final String examId;
  final int seed;
  final List<ExamQuestion> questions;

  /// 与 [questions] 一一对应，总和恒为 100。
  final List<int> points;

  /// 来自优先池的题数。
  final int priorityCount;

  List<String> get questionIds => [for (final q in questions) q.id];
}
