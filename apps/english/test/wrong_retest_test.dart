import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spaced_review.dart';
import 'package:lelexue_english/domain/wrong_retest.dart';

void main() {
  const book = WrongBook({'q1', 'q2', 'q3', 'q4'});

  test('强化队列知识点的错题优先，其余保持加入顺序', () {
    final r = pickWrongRetest(
      book: book,
      questionKnowledgePoints: {'q3': 'kpA', 'q1': 'kpB'},
      strengthenIds: {'kpA'},
    );
    expect(r, ['q3', 'q1', 'q2', 'q4']);
  });

  test('不超过上限，上限非正返回空', () {
    expect(pickWrongRetest(book: book, limit: 2), ['q1', 'q2']);
    expect(pickWrongRetest(book: book, limit: 0), isEmpty);
  });

  test('回做正确后移出，不再被挑中', () {
    final b = book.recordAnswer(questionId: 'q1', correct: true);
    expect(pickWrongRetest(book: b), ['q2', 'q3', 'q4']);
  });

  test('错题本序列化往返保持顺序', () {
    final b = WrongBook.fromJson(book.toJson());
    expect(b.questionIds.toList(), ['q1', 'q2', 'q3', 'q4']);
  });
}
