import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/feedback_queue.dart';
import 'package:lelexue_english/domain/question_feedback.dart';
import 'package:lelexue_english/ui/feedback_button.dart';

class _Mem implements FeedbackQueueStore {
  List<String> lines = [];
  bool fail = false;
  @override
  Future<List<String>> read() async => List.of(lines);
  @override
  Future<void> write(List<String> l) async {
    if (fail) throw StateError('x');
    lines = l;
  }
}

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 8);
  test('截止时间为提交后 48 小时，超过才算逾期', () {
    final f = QuestionFeedback(
      questionId: 'q1',
      reason: FeedbackReason.wrongAnswer,
      createdAt: t0,
    );
    expect(f.dueAt, t0.add(const Duration(hours: 48)));
    expect(f.isOverdue(t0.add(const Duration(hours: 48))), isFalse);
    expect(f.isOverdue(t0.add(const Duration(hours: 49))), isTrue);
  });

  test('题目 id 不能为空；备注去空白并限长', () {
    expect(
      () => QuestionFeedback(
        questionId: ' ',
        reason: FeedbackReason.other,
        createdAt: t0,
      ),
      throwsArgumentError,
    );
    final f = QuestionFeedback(
      questionId: 'q',
      reason: FeedbackReason.other,
      createdAt: t0,
      note: '  ${List.filled(300, '字').join()}  ',
    );
    expect(f.note.runes.length, feedbackNoteLimit);
  });

  test('入队后按先后读出，序列化往返一致', () async {
    final q = FeedbackQueue(store: _Mem());
    for (final id in ['a', 'b']) {
      expect(
        await q.submit(
          QuestionFeedback(
            questionId: id,
            reason: FeedbackReason.badAudio,
            createdAt: t0,
            note: '没声音',
          ),
        ),
        isTrue,
      );
    }
    final p = await q.pending();
    expect(p.map((e) => e.questionId), ['a', 'b']);
    expect(p.first.reason, FeedbackReason.badAudio);
    expect(p.first.note, '没声音');
    expect(p.first.createdAt, t0);
  });

  test('存储失败时 submit 返回 false，不抛错', () async {
    final q = FeedbackQueue(store: _Mem()..fail = true);
    expect(
      await q.submit(
        QuestionFeedback(
          questionId: 'a',
          reason: FeedbackReason.other,
          createdAt: t0,
        ),
      ),
      isFalse,
    );
  });

  testWidgets('点按钮选原因后入队并提示已收到', (tester) async {
    final q = FeedbackQueue(store: _Mem());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedbackButton(questionId: 'q9', queue: q, clock: () => t0),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('feedback-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feedback-wrongAnswer')));
    await tester.pumpAndSettle();
    expect(find.textContaining('已收到，谢谢你帮我们改进'), findsOneWidget);
    final p = await q.pending();
    expect(p.single.questionId, 'q9');
    expect(p.single.reason, FeedbackReason.wrongAnswer);
  });
}
