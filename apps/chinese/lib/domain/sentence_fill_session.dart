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
  });

  /// 题目 id，上报时作为 itemId 使用。
  final String id;

  /// 句子，空缺处用 `___` 表示。
  final String sentence;

  /// 候选词，顺序即展示顺序。
  final List<GameItem> options;

  /// 正确答案，必须是 [options] 之一。
  final GameItem answer;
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
  /// [requeueOnWrong]：CH-66-b A2，答错后由 [continueAfterWrong] 把该题放入队尾再出一次，
  /// 答对才算过；默认 false 保持原「留在本题立即重试」。
  SentenceFillSession(
    this.config, {
    DateTime Function()? clock,
    this.requeueOnWrong = false,
  }) : _queue = List.of(config.questions),
       _clock = clock ?? DateTime.now {
    _since = _clock();
  }

  final SentenceFillConfig config;
  final DateTime Function() _clock;
  late DateTime _since;
  final bool requeueOnWrong;
  final List<SentenceFillQuestion> _queue;
  int _index = 0;
  int _solved = 0;

  /// 已答对的题数。
  int get solvedCount => _solved;

  int get total => config.questions.length;

  bool get isComplete => _index >= _queue.length;

  /// 当前题；全部答完后为 null。
  SentenceFillQuestion? get current => isComplete ? null : _queue[_index];

  /// 答错讲解后点「继续」：把当前题放入队尾，进入下一题（仅 [requeueOnWrong] 时有效）。
  void continueAfterWrong() {
    final q = current;
    if (q == null || !requeueOnWrong) return;
    _queue.add(q);
    _index++;
  }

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
      _index++;
      _solved++;
      return SentenceFillOutcome.correct;
    }
    return SentenceFillOutcome.wrong;
  }
}
