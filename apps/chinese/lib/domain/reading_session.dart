// 语文第 1 单元：阅读选择题的数据与答题状态（§6B 第 4 步「分析内容主要意思」）。
//
// 纯学科内逻辑，不属于共通玩法框架。短文与题目为语文对话原创（0003）。

import 'option_shuffle.dart';

/// 一道阅读选择题。
class ReadingQuestion {
  const ReadingQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.answerIndex,
    this.answerSentence,
    this.why,
  });

  final String id;
  final String question;
  final List<String> options;
  final int answerIndex;

  /// 答案句在短文中的句序号（0 起，按 splitSentences 切分）；为空则走选择题。
  final int? answerSentence;

  /// 一句讲解：为什么是这个答案、依据在短文哪一句（答错时给学生看）。
  final String? why;
}

/// 一篇短文及其题目。解析自 chinese-unit1.json 的 stepD_reading。
class ReadingData {
  const ReadingData({required this.passage, required this.questions});

  final String passage;
  final List<ReadingQuestion> questions;

  /// 每题都带 answerSentence 才能用「短文圈句」，否则回退选择题页面。
  bool get supportsCircle => questions.every((q) => q.answerSentence != null);

  /// 字段缺失、类型不符或答案越界时抛出 FormatException。
  factory ReadingData.fromJson(Map<String, dynamic> json, {int? unit}) {
    final passage = json['passage'];
    if (passage is! String || passage.isEmpty) {
      throw const FormatException('缺少字段 passage');
    }
    final raw = json['questions'];
    if (raw is! List || raw.isEmpty) {
      throw const FormatException('questions 必须是非空列表');
    }
    final questions = raw.map((e) {
      final m = e as Map<String, dynamic>;
      final id = m['id'];
      final question = m['question'];
      final options = m['options'];
      final answerIndex = m['answerIndex'];
      if (id is! String || question is! String) {
        throw const FormatException('题目缺少 id 或 question');
      }
      if (options is! List ||
          options.length < 2 ||
          options.any((o) => o is! String)) {
        throw FormatException('题目 $id 的选项不合法');
      }
      if (answerIndex is! int ||
          answerIndex < 0 ||
          answerIndex >= options.length) {
        throw FormatException('题目 $id 的答案下标越界');
      }
      final sentence = m['answerSentence'];
      if (sentence != null && (sentence is! int || sentence < 0)) {
        throw FormatException('题目 $id 的 answerSentence 不合法');
      }
      // CH-121：按题 id 固定洗牌，答案不再恒在第 1 项。
      // CH-123：各单元题 id 都是 r1～r7，种子带单元号才不会洗出同一排列。
      final seed = unit == null ? id : 'u$unit-$id';
      final sh = shuffleOptions(seed, options.cast<String>(), answerIndex);
      final why = m['why'];
      if (why != null && (why is! String || why.isEmpty)) {
        throw FormatException('题目 $id 的 why 不合法');
      }
      return ReadingQuestion(
        why: why as String?,
        answerSentence: sentence as int?,
        id: id,
        question: question,
        options: sh.options,
        answerIndex: sh.answerIndex,
      );
    }).toList();
    return ReadingData(passage: passage, questions: questions);
  }
}

/// 单次作答的结果。
enum ReadingOutcome { correct, wrong }

/// 阅读选择题的答题状态：答对进入下一题；答错先翻讲解，点「继续」后该题移到队尾再出一次（CH-RV-92 A2）。
class ReadingSession {
  ReadingSession(this.data);

  final ReadingData data;
  late final List<ReadingQuestion> _queue = List.of(data.questions);
  int _index = 0;
  bool _wrongPending = false;

  int get total => data.questions.length;

  /// 已答对的题数。
  int get solvedCount => _index;

  bool get isComplete => _index >= total;

  /// 当前题刚答错、等待「继续」。
  bool get wrongPending => _wrongPending;

  /// 当前题；全部答完后为 null。
  ReadingQuestion? get current => isComplete ? null : _queue[_index];

  /// 答错讲解点「继续」：当前题移到队尾，下一题上来；该题答对才算过。
  void continueAfterWrong() {
    if (!_wrongPending) return;
    _wrongPending = false;
    _queue.add(_queue.removeAt(_index));
  }

  /// 圈选第 [sentenceIndex] 句（短文圈句）：圈对进入下一题，圈错可无限重圈（不进队尾）。
  ReadingOutcome circle(int sentenceIndex) {
    final q = current;
    if (q == null || _wrongPending) return ReadingOutcome.wrong;
    if (sentenceIndex == q.answerSentence) {
      _index++;
      return ReadingOutcome.correct;
    }
    return ReadingOutcome.wrong;
  }

  /// 选择第 [optionIndex] 个选项。全部答完或等待「继续」时调用无效并返回 wrong。
  ReadingOutcome pick(int optionIndex) {
    final q = current;
    if (q == null || _wrongPending) return ReadingOutcome.wrong;
    if (optionIndex == q.answerIndex) {
      _index++;
      return ReadingOutcome.correct;
    }
    _wrongPending = true;
    return ReadingOutcome.wrong;
  }
}
