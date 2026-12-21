import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/feedback_queue.dart';
import '../domain/question_feedback.dart';

/// 错题反馈入口（WBS 2.6）：选一个原因即提交，进入抽检队列，48 小时内处理。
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
    final ok = await (queue ?? FeedbackQueue.instance).submit(
      QuestionFeedback(
        questionId: questionId,
        reason: reason,
        createdAt: (clock ?? DateTime.now)(),
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '已收到，我们会在 48 小时内处理' : '提交失败，请稍后再试')),
    );
  }

  @override
  Widget build(BuildContext context) => LxButton.secondary(
    key: const Key('feedback-button'),
    onPressed: () => _pick(context),
    label: '题目有问题？',
  );
}
