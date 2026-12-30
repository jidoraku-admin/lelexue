import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/feedback_backfill.dart';
import 'package:lelexue_english/data/feedback_queue.dart';
import 'package:lelexue_english/domain/question_feedback.dart';
import 'package:shared/feedback/feedback.dart' hide FeedbackReason;
import 'package:shared_preferences/shared_preferences.dart';

class _MemQueue implements FeedbackQueueStore {
  List<String> lines = [];
  @override
  Future<List<String>> read() async => List.of(lines);
  @override
  Future<void> write(List<String> l) async => lines = List.of(l);
}

/// 早先只存在本地抽检队列、没发给服务端的反馈，补发一次。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<FeedbackQueue> queueWith(int n) async {
    final q = FeedbackQueue(store: _MemQueue());
    for (var i = 0; i < n; i++) {
      await q.submit(
        QuestionFeedback(
          questionId: 'q$i',
          reason: FeedbackReason.wrongAnswer,
          createdAt: DateTime.utc(2026, 12, 20, 1, i),
        ),
      );
    }
    return q;
  }

  test('队列里早先的反馈补发一次，之后不再重发', () async {
    final q = await queueWith(3);
    final c = FakeFeedbackClient();
    expect(await backfillFeedbackQueue(queue: q, client: c), 3);
    expect(c.submitted.map((s) => s.context.targetId), ['q0', 'q1', 'q2']);
    expect(c.submitted.first.context.subject, 'english');
    // 补发完后又有新提交（已直接发给服务端）：不再补发
    await q.submit(
      QuestionFeedback(
        questionId: 'q9',
        reason: FeedbackReason.other,
        createdAt: DateTime.utc(2026, 12, 30),
      ),
    );
    expect(await backfillFeedbackQueue(queue: q, client: c), 0);
    expect(c.submitted, hasLength(3));
  });

  test('发不出去时停下，下次接着发（不重复已发的）', () async {
    final q = await queueWith(3);
    final bad = FakeFeedbackClient(result: FeedbackResult.failed);
    expect(await backfillFeedbackQueue(queue: q, client: bad), 0);
    final c = FakeFeedbackClient();
    expect(await backfillFeedbackQueue(queue: q, client: c), 3);
    // 中途断网：只发了一条
    SharedPreferences.setMockInitialValues({});
    final q2 = await queueWith(3);
    final flaky = _Flaky();
    expect(await backfillFeedbackQueue(queue: q2, client: flaky), 1);
    final c2 = FakeFeedbackClient();
    expect(await backfillFeedbackQueue(queue: q2, client: c2), 2);
    expect(c2.submitted.map((s) => s.context.targetId), ['q1', 'q2']);
  });

  test('队列是空的：什么都不发', () async {
    final c = FakeFeedbackClient();
    expect(await backfillFeedbackQueue(queue: await queueWith(0), client: c), 0);
    expect(c.submitted, isEmpty);
  });
}

class _Flaky implements FeedbackClient {
  int n = 0;
  @override
  Future<FeedbackResult> submit(FeedbackSubmission s) async =>
      n++ == 0 ? FeedbackResult.ok : FeedbackResult.failed;
}
