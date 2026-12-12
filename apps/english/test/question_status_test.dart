import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/question_status.dart';

void main() {
  const draft = QuestionRecord(
    id: 'q1',
    version: 1,
    status: QuestionStatus.draft,
  );

  test('主路径：草稿→待审→通过→下线', () {
    final p = submitForReview(draft);
    expect(p.status, QuestionStatus.pendingReview);
    final pub = approve(p, byHuman: true);
    expect(pub.status, QuestionStatus.published);
    expect(isServable(pub), isTrue);
    final r = retire(pub);
    expect(r.status, QuestionStatus.retired);
    expect(isServable(r), isFalse);
  });

  test('打回回到草稿并记录原因，原因不能为空', () {
    final p = submitForReview(draft);
    expect(() => reject(p, reason: ' '), throwsA(isA<IllegalTransition>()));
    final d = reject(p, reason: '选项重复');
    expect(d.status, QuestionStatus.draft);
    expect(d.rejectReason, '选项重复');
  });

  test('没有真人审核不能发布；草稿不能直接发布', () {
    final p = submitForReview(draft);
    expect(() => approve(p, byHuman: false), throwsA(isA<IllegalTransition>()));
    expect(
      () => approve(draft, byHuman: true),
      throwsA(isA<IllegalTransition>()),
    );
  });

  test('修改已发布题目升版本并回到待审，不再对学生可见', () {
    final pub = approve(submitForReview(draft), byHuman: true);
    final v2 = reviseContent(pub);
    expect(v2.version, 2);
    expect(v2.status, QuestionStatus.pendingReview);
    expect(isServable(v2), isFalse);
    expect(() => reviseContent(draft), throwsA(isA<IllegalTransition>()));
  });

  test('retired 不可恢复', () {
    final r = retire(approve(submitForReview(draft), byHuman: true));
    expect(() => submitForReview(r), throwsA(isA<IllegalTransition>()));
    expect(() => approve(r, byHuman: true), throwsA(isA<IllegalTransition>()));
    expect(() => reviseContent(r), throwsA(isA<IllegalTransition>()));
  });

  test('状态编码与 question-model 枚举一致', () {
    expect(QuestionStatus.values.map((s) => s.code), [
      'draft',
      'pending_review',
      'published',
      'retired',
    ]);
    expect(
      QuestionStatus.parse('pending_review'),
      QuestionStatus.pendingReview,
    );
    expect(() => QuestionStatus.parse('x'), throwsArgumentError);
  });
}
