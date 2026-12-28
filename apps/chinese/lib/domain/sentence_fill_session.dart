// §6B「句中运用」：句中选词填空的作答逻辑。
//
// 每题给出一个带空缺的句子，列出几个候选词，要求点选能填进空缺的词。
// 与界面分离，便于单测。只判断对错与用时，通过 SentenceFillConfig.onAnswer 上报；
// 计分与记录由调用方处理（0010：框架不计分）。
// 错误不扣分，允许立即重试（docs/product/chinese.md 第 2 节「错误处理」）。

import 'package:shared/game_kit/game_kit.dart';

/// 一道句中选词填空题。
class SentenceFillQuestion {
  const SentenceFillQuestion({
    required this.id,
    required this.sentence,
    required this.options,
    required this.answer,
    this.explain,
  });

  /// 题目 id，上报时作为 itemId 使用。
  final String id;

  /// 句子，空缺处用 `___` 表示。
  final String sentence;

  /// 候选词，顺序即展示顺序。
  final List<GameItem> options;

  /// 正确答案，必须是 [options] 之一。
  final GameItem answer;

  /// 答错时的一句讲解（为什么对、易错项错在哪）；没有则用通用提示。
  final String? explain;
}

/// 一次句中选词填空的配置。
class SentenceFillConfig {
  SentenceFillConfig({required this.questions, required this.onAnswer}) {
    if (questions.isEmpty) {
      throw ArgumentError('questions 不能为空');
    }
    for (final q in questions) {
      if (!q.sentence.contains('___')) {
        throw ArgumentError('句子缺少空缺标记 ___：${q.id}');
      }
      if (q.options.length < 2) {
        throw ArgumentError('每题至少 2 个候选词：${q.id}');
      }
      if (!q.options.any((o) => o.id == q.answer.id)) {
        throw ArgumentError('答案必须在候选词中：${q.id}');
      }
      if (q.options.map((o) => o.id).toSet().length != q.options.length) {
        throw ArgumentError('候选词 id 不能重复：${q.id}');
      }
    }
  }

  final List<SentenceFillQuestion> questions;
  final AnswerReporter onAnswer;
}

/// 一次点选的结果。
enum SentenceFillOutcome { correct, wrong }

class SentenceFillSession {
  SentenceFillSession(this.config, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _since = _clock();
  }

  final SentenceFillConfig config;
  final DateTime Function() _clock;
  late DateTime _since;
  int _index = 0;

  /// 本组出题队列；答错后该题经 [continueAfterWrong] 移到队尾再出一次（CH-RV-92 A2）。
  late final List<SentenceFillQuestion> _queue = List.of(config.questions);
  bool _wrongPending = false;

  /// 已答对的题数。
  int get solvedCount => _index;

  int get total => config.questions.length;

  /// 当前题刚答错、等待「继续」。
  bool get wrongPending => _wrongPending;

  /// 答错讲解点「继续」：当前题移到队尾，下一题上来；该题答对才算过。
  void continueAfterWrong() {
    if (!_wrongPending) return;
    _wrongPending = false;
    final q = _queue.removeAt(_index);
    _queue.add(q);
  }

  bool get isComplete => _index >= _queue.length;

  /// 当前题；全部答完后为 null。
  SentenceFillQuestion? get current => isComplete ? null : _queue[_index];

  /// 点选当前题的第 [optionIndex] 个候选词。
  /// 答对则进入下一题；答错留在本题，允许立即重试。
  SentenceFillOutcome pick(int optionIndex) {
    final q = current;
    if (q == null) {
      throw StateError('句中选词填空已全部完成');
    }
    if (optionIndex < 0 || optionIndex >= q.options.length) {
      throw RangeError.index(optionIndex, q.options, 'optionIndex');
    }
    final chosen = q.options[optionIndex];
    final correct = chosen.id == q.answer.id;
    final now = _clock();
    config.onAnswer(
      GameAnswer(
        itemId: q.id,
        correct: correct,
        durationMs: now.difference(_since).inMilliseconds,
      ),
    );
    _since = now;
    if (correct) {
      _wrongPending = false;
      _index++;
      return SentenceFillOutcome.correct;
    }
    _wrongPending = true;
    return SentenceFillOutcome.wrong;
  }
}
