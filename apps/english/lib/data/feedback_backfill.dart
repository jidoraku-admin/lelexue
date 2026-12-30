import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart' hide FeedbackReason;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/question_feedback.dart';
import '../feedback_entry.dart' show englishFeedbackClient;
import 'feedback_queue.dart';

/// 已补发到第几条（按本地抽检队列的顺序）。补发完不再动。
const String feedbackBackfillKey = 'english.feedback.backfilled.n';

/// 把「报告问题」真正发给服务端之前只存在本地抽检队列的反馈补发一次（此前界面说「已收到」，其实没发）。
/// 每发成功一条就记下进度，断网或被限流时停下，下次进入接着发；之后新提交的已经直接发给服务端，
/// 所以只补发修复上线时队列里已有的那些：第一次运行时把队列长度当作上限记下来。返回本次补发的条数。
Future<int> backfillFeedbackQueue({
  FeedbackQueue? queue,
  FeedbackClient? client,
}) async {
  final prefs = await SharedPreferences.getInstance();
  const limitKey = 'english.feedback.backfillLimit';
  final pending = await (queue ?? FeedbackQueue.instance).pending();
  final limit = prefs.getInt(limitKey) ?? pending.length;
  if (prefs.getInt(limitKey) == null) await prefs.setInt(limitKey, limit);
  var done = prefs.getInt(feedbackBackfillKey) ?? 0;
  if (done >= limit) return 0;
  final c = client ?? englishFeedbackClient;
  var sent = 0;
  while (done < limit && done < pending.length) {
    final f = pending[done];
    FeedbackResult r;
    try {
      r = await c.submit(
        FeedbackSubmission(
          role: FeedbackRole.student,
          context: FeedbackContext(
            subject: 'english',
            targetKind: FeedbackTargetKind.game,
            targetId: f.questionId,
            sceneId: f.questionId,
          ),
          type: FeedbackType.correction,
          wrongTarget: 'question',
          wrongKind: switch (f.reason) {
            FeedbackReason.wrongAnswer => FeedbackWrongKind.wrongAnswer,
            FeedbackReason.unclearQuestion => FeedbackWrongKind.unclear,
            FeedbackReason.badAudio => FeedbackWrongKind.wrongPictureSound,
            FeedbackReason.other => FeedbackWrongKind.other,
          },
          expected: feedbackUnsure,
        ),
      );
    } catch (_) {
      break;
    }
    if (r != FeedbackResult.ok) break;
    done++;
    sent++;
    await prefs.setInt(feedbackBackfillKey, done);
  }
  return sent;
}

/// 进入英语时补发一次本地队列里早先没发出去的反馈；不影响界面。
class FeedbackBackfillScope extends StatefulWidget {
  const FeedbackBackfillScope({super.key, required this.child});

  final Widget child;

  @override
  State<FeedbackBackfillScope> createState() => _FeedbackBackfillScopeState();
}

class _FeedbackBackfillScopeState extends State<FeedbackBackfillScope> {
  @override
  void initState() {
    super.initState();
    backfillFeedbackQueue().catchError((_) => 0);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
