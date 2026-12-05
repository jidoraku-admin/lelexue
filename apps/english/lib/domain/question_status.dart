/// 题目状态流转（WBS 2.3，英语-09）。
///
/// 依据 docs/architecture/shared/question-model.md §4：
/// draft → pending_review → published → retired；待审可打回到 draft（须记录原因）。
/// 已发布题目修改内容须升版本并回到待审；retired 不可恢复。
library;

enum QuestionStatus {
  draft('draft'),
  pendingReview('pending_review'),
  published('published'),
  retired('retired');

  const QuestionStatus(this.code);
  final String code;

  static QuestionStatus parse(String code) => QuestionStatus.values.firstWhere(
        (s) => s.code == code,
        orElse: () => throw ArgumentError('未知状态: $code'),
      );
}

/// 一道题在流转中的快照。
class QuestionRecord {
  const QuestionRecord({
    required this.id,
    required this.version,
    required this.status,
    this.hasPassedReview = false,
    this.rejectReason,
  });

  final String id;
  final int version;
  final QuestionStatus status;

  /// 当前版本是否已有 `review.result = pass` 的真人审核记录。
  final bool hasPassedReview;
  final String? rejectReason;
}

class IllegalTransition implements Exception {
  IllegalTransition(this.message);
  final String message;
  @override
  String toString() => 'IllegalTransition: $message';
}

/// 提交审核：draft → pending_review。
QuestionRecord submitForReview(QuestionRecord q) {
  _require(q.status == QuestionStatus.draft, '只有草稿可以提交审核');
  return QuestionRecord(
      id: q.id, version: q.version, status: QuestionStatus.pendingReview);
}

/// 审核通过：pending_review → published，必须是真人审核。
QuestionRecord approve(QuestionRecord q, {required bool byHuman}) {
  _require(q.status == QuestionStatus.pendingReview, '只有待审题目可以通过');
  _require(byHuman, '发布前必须有真人审核记录');
  return QuestionRecord(
      id: q.id,
      version: q.version,
      status: QuestionStatus.published,
      hasPassedReview: true);
}

/// 打回：pending_review → draft，必须写原因。
QuestionRecord reject(QuestionRecord q, {required String reason}) {
  _require(q.status == QuestionStatus.pendingReview, '只有待审题目可以打回');
  _require(reason.trim().isNotEmpty, '打回必须记录原因');
  return QuestionRecord(
      id: q.id,
      version: q.version,
      status: QuestionStatus.draft,
      rejectReason: reason.trim());
}

/// 修改已发布题目：生成新版本（version + 1），回到待审。
QuestionRecord reviseContent(QuestionRecord q) {
  _require(q.status == QuestionStatus.published, '只有已发布题目的修改才生成新版本');
  return QuestionRecord(
      id: q.id, version: q.version + 1, status: QuestionStatus.pendingReview);
}

/// 下线（抽检不合格或教材版本变化）：published → retired，不可恢复。
QuestionRecord retire(QuestionRecord q) {
  _require(q.status == QuestionStatus.published, '只有已发布题目可以下线');
  return QuestionRecord(
      id: q.id,
      version: q.version,
      status: QuestionStatus.retired,
      hasPassedReview: q.hasPassedReview);
}

/// 学生端只能看到已发布且有通过记录的题。
bool isServable(QuestionRecord q) =>
    q.status == QuestionStatus.published && q.hasPassedReview;

void _require(bool ok, String msg) {
  if (!ok) throw IllegalTransition(msg);
}
