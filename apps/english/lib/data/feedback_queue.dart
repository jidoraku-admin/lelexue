import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/question_feedback.dart';

/// 抽检队列最大条数，超出时丢弃最早的，防止无限增长。
const feedbackQueueLimit = 500;

abstract class FeedbackQueueStore {
  Future<List<String>> read();
  Future<void> write(List<String> lines);
}

class SharedPrefsFeedbackQueue implements FeedbackQueueStore {
  const SharedPrefsFeedbackQueue();

  static const _key = 'english.feedback.queue';

  @override
  Future<List<String>> read() async =>
      (await SharedPreferences.getInstance()).getStringList(_key) ?? <String>[];

  @override
  Future<void> write(List<String> lines) async =>
      (await SharedPreferences.getInstance()).setStringList(_key, lines);
}

/// 错题反馈抽检队列：提交即入队，由上线后的抽检流程取走处理。
class FeedbackQueue {
  FeedbackQueue({FeedbackQueueStore? store})
    : _store = store ?? const SharedPrefsFeedbackQueue();

  static FeedbackQueue instance = FeedbackQueue();

  final FeedbackQueueStore _store;
  Future<void> _chain = Future<void>.value();

  /// 入队。写入串行；失败时返回 false，不影响学习流程。
  Future<bool> submit(QuestionFeedback f) {
    final done = _chain
        .then((_) async {
          final lines = await _store.read();
          lines.add(jsonEncode(f.toJson()));
          final overflow = lines.length - feedbackQueueLimit;
          if (overflow > 0) lines.removeRange(0, overflow);
          await _store.write(lines);
          return true;
        })
        .catchError((Object _) => false);
    _chain = done;
    return done;
  }

  /// 按提交先后读取待处理反馈。
  Future<List<QuestionFeedback>> pending() async {
    await _chain;
    return [
      for (final l in await _store.read())
        QuestionFeedback.fromJson(jsonDecode(l) as Map<String, dynamic>),
    ];
  }
}
