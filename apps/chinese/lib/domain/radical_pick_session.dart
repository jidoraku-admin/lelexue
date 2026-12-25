// §6B「字义与词义」第 1 步：偏旁选字的作答逻辑。
//
// 每题给出一个偏旁，并列出若干候选字，要求点选带该偏旁的字。
// 与界面分离，便于单测。只判断对错与用时，通过 RadicalPickConfig.onAnswer 上报；
// 计分与记录由调用方处理（0010：框架不计分）。
// 错误不扣分，允许立即重试（docs/product/chinese.md 第 2 节「错误处理」）。

import 'package:shared/game_kit/game_kit.dart';

/// 一道偏旁选字题。
class RadicalQuestion {
  const RadicalQuestion({
    required this.radical,
    required this.options,
    required this.answer,
    this.sound = false,
    this.clue,
  });

  /// 题干：偏旁（例如「扌」）；[sound] 为 true 时是拼音（例如「zhāo」）。
  final String radical;

  /// 字音辨认题（CH-94）：题干给拼音，选读这个音的字。
  final bool sound;

  /// 候选字，顺序即展示顺序。
  final List<GameItem> options;

  /// 正确答案，必须是 [options] 之一。
  final GameItem answer;

  /// 答案字的字义或本课词语提示（例如「吞（ ）：把东西咽下去」）；没有数据时为空。
  final String? clue;
}

/// 一次偏旁选字的配置。
class RadicalPickConfig {
  RadicalPickConfig({required this.questions, required this.onAnswer}) {
    if (questions.isEmpty) {
      throw ArgumentError('questions 不能为空');
    }
    for (final q in questions) {
      if (q.options.length < 2) {
        throw ArgumentError('每题至少 2 个候选字：${q.answer.prompt}');
      }
      if (!q.options.any((o) => o.id == q.answer.id)) {
        throw ArgumentError('答案必须在候选字中：${q.answer.prompt}');
      }
      if (q.options.map((o) => o.id).toSet().length != q.options.length) {
        throw ArgumentError('候选字 id 不能重复：${q.answer.prompt}');
      }
    }
  }

  final List<RadicalQuestion> questions;
  final AnswerReporter onAnswer;
}

/// 一次点选的结果。
enum RadicalOutcome { correct, wrong }

class RadicalPickSession {
  /// [requeueOnWrong] 为 true 时（CH-66-b A2）：答错的题放到本组队尾再出一次，
  /// 答对才算过；为 false 时答错留在本题，立即重试。
  RadicalPickSession(
    this.config, {
    DateTime Function()? clock,
    this.requeueOnWrong = false,
  }) : _clock = clock ?? DateTime.now,
       _queue = List.of(config.questions) {
    _since = _clock();
  }

  final bool requeueOnWrong;
  final List<RadicalQuestion> _queue;

  final RadicalPickConfig config;
  final DateTime Function() _clock;
  late DateTime _since;
  int _index = 0;

  /// 已答对的题数。
  int get solvedCount => _index;

  int get total => config.questions.length;

  bool get isComplete => _index >= _queue.length;

  /// 当前题；全部答完后为 null。
  RadicalQuestion? get current => isComplete ? null : _queue[_index];

  /// 点选当前题的第 [optionIndex] 个候选字。
  /// 答对则进入下一题；答错留在本题，允许立即重试。
  RadicalOutcome pick(int optionIndex) {
    final q = current;
    if (q == null) {
      throw StateError('偏旁选字已全部完成');
    }
    if (optionIndex < 0 || optionIndex >= q.options.length) {
      throw RangeError.index(optionIndex, q.options, 'optionIndex');
    }
    final chosen = q.options[optionIndex];
    final correct = chosen.id == q.answer.id;
    final now = _clock();
    config.onAnswer(
      GameAnswer(
        itemId: q.answer.id,
        correct: correct,
        durationMs: now.difference(_since).inMilliseconds,
      ),
    );
    _since = now;
    if (correct) {
      _index++;
      return RadicalOutcome.correct;
    }
    if (requeueOnWrong && _index < _queue.length - 1) {
      _queue
        ..removeAt(_index)
        ..add(q);
    }
    return RadicalOutcome.wrong;
  }
}
