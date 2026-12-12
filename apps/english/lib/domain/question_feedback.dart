/// 错题反馈（WBS 2.6，英语-99）。
///
/// 学生或家长认为题目有误时提交反馈，进入抽检队列，48 小时内处理（真人 2026-12-12：入口先做，
/// 反馈先进队列，上线后由抽检处理）。反馈不含姓名等个人信息，备注限长并去掉首尾空白。
library;

/// 抽检处理时限。
const feedbackDueWindow = Duration(hours: 48);

/// 备注最大字数。
const feedbackNoteLimit = 200;

enum FeedbackReason { wrongAnswer, unclearQuestion, badAudio, other }

class QuestionFeedback {
  QuestionFeedback({
    required this.questionId,
    required this.reason,
    required this.createdAt,
    String note = '',
  }) : note = _clean(note) {
    if (questionId.trim().isEmpty) {
      throw ArgumentError('反馈必须指明题目 id');
    }
  }

  factory QuestionFeedback.fromJson(Map<String, dynamic> j) => QuestionFeedback(
    questionId: j['questionId'] as String,
    reason: FeedbackReason.values.byName(j['reason'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
    note: (j['note'] as String?) ?? '',
  );

  final String questionId;
  final FeedbackReason reason;
  final DateTime createdAt;
  final String note;

  /// 处理截止时间：提交后 48 小时。
  DateTime get dueAt => createdAt.add(feedbackDueWindow);

  bool isOverdue(DateTime now) => now.isAfter(dueAt);

  Map<String, dynamic> toJson() => {
    'questionId': questionId,
    'reason': reason.name,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (note.isNotEmpty) 'note': note,
  };

  static String _clean(String s) {
    final t = s.trim();
    return t.runes.length <= feedbackNoteLimit
        ? t
        : String.fromCharCodes(t.runes.take(feedbackNoteLimit));
  }
}
