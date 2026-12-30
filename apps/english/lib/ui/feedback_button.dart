import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' hide FeedbackReason;
import 'package:shared/widgets/widgets.dart';

import '../data/feedback_queue.dart';
import '../feedback_entry.dart' show englishFeedbackClient;
import '../domain/question_feedback.dart';

/// 错题反馈入口（WBS 2.6）：选一个原因即提交，进入抽检队列。
class FeedbackButton extends StatelessWidget {
  const FeedbackButton({
    super.key,
    required this.questionId,
    this.queue,
    this.clock,
  });

  final String questionId;
  final FeedbackQueue? queue;
  final DateTime Function()? clock;

  static const labels = {
    FeedbackReason.wrongAnswer: '答案有误',
    FeedbackReason.unclearQuestion: '题目看不懂',
    FeedbackReason.badAudio: '声音有问题',
    FeedbackReason.other: '其他',
  };

  Future<void> _pick(BuildContext context) async {
    final reason = await showDialog<FeedbackReason>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('这道题哪里不对？'),
        children: [
          for (final e in labels.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: LxButton.secondary(
                key: Key('feedback-${e.key.name}'),
                onPressed: () => Navigator.pop(c, e.key),
                label: e.value,
              ),
            ),
        ],
      ),
    );
    if (reason == null) return;
    final created = (clock ?? DateTime.now)();
    // 本机留一份（抽检队列），同时真的发给服务端：此前只写本机，界面却说「已收到」。
    await (queue ?? FeedbackQueue.instance).submit(
      QuestionFeedback(questionId: questionId, reason: reason, createdAt: created),
    );
    var result = FeedbackResult.failed;
    try {
      result = await englishFeedbackClient.submit(
        FeedbackSubmission(
          role: FeedbackRole.student,
          context: FeedbackContext(
            subject: 'english',
            targetKind: FeedbackTargetKind.game,
            targetId: questionId,
            sceneId: questionId,
          ),
          type: FeedbackType.correction,
          wrongTarget: 'question',
          wrongKind: switch (reason) {
            FeedbackReason.wrongAnswer => FeedbackWrongKind.wrongAnswer,
            FeedbackReason.unclearQuestion => FeedbackWrongKind.unclear,
            FeedbackReason.badAudio => FeedbackWrongKind.wrongPictureSound,
            FeedbackReason.other => FeedbackWrongKind.other,
          },
          expected: feedbackUnsure,
        ),
      );
    } catch (_) {}
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          FeedbackResult.ok => '已收到，谢谢你帮我们改进',
          FeedbackResult.rateLimited => '今天提交得够多啦，明天再来吧。',
          FeedbackResult.queued => '没发出去，已保存，会再试',
          _ => '没发出去，请稍后再试',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LxButton.secondary(
    key: const Key('feedback-button'),
    onPressed: () => _pick(context),
    label: '题目有问题？',
  );
}
