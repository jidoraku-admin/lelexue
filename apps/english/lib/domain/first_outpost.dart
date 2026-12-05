/// 首个据点（WBS 4.3，英语-16）：领域逻辑。
///
/// 依据 docs/product/english-user-attraction.md §2.2 第 3 步与 §2.1：
/// - 选一个最容易成功的词汇道具（看图选词，沿用 8.2 的题目结构）；
/// - 保证 2–3 次尝试内完成：第 2 次答错后收窄为两个选项，第 3 次必能完成；
/// - 首次进入后 5 分钟内完成（[firstOutpostBudgetSeconds]）。
/// 界面接入（成功闪光、小乐喝彩）待做。
library;

import 'choose_question.dart';

/// 首次进入后完成首个据点的时间上限（秒）。
const int firstOutpostBudgetSeconds = 300;

/// 最多尝试次数。
const int firstOutpostMaxAttempts = 3;

/// 选最易的一题：选项最少者优先，其次答案词最短，再按原顺序。
/// 结构不合格（选项不足、答案越界）的题跳过；没有可用题时返回 null。
ChooseQuestion? pickEasiestWord(List<ChooseQuestion> bank) {
  ChooseQuestion? best;
  for (final q in bank) {
    if (q.options.length < 2) continue;
    if (q.answerIndex < 0 || q.answerIndex >= q.options.length) continue;
    if (best == null || _easier(q, best)) best = q;
  }
  return best;
}

bool _easier(ChooseQuestion candidate, ChooseQuestion current) {
  final byCount = candidate.options.length.compareTo(current.options.length);
  if (byCount != 0) return byCount < 0;
  final a = current.options[current.answerIndex].length;
  final b = candidate.options[candidate.answerIndex].length;
  return b < a;
}

enum FirstOutpostState { playing, lit }

/// 一次首个据点会话。选项索引始终指原题的选项下标。
class FirstOutpostSession {
  FirstOutpostSession(this.question) {
    if (question.options.length < 2 ||
        question.answerIndex < 0 ||
        question.answerIndex >= question.options.length) {
      throw ArgumentError('首个据点题目不合格：${question.id}');
    }
  }

  final ChooseQuestion question;

  int _attempts = 0;
  int _elapsed = 0;
  FirstOutpostState _state = FirstOutpostState.playing;

  int get attempts => _attempts;
  int get elapsedSeconds => _elapsed;
  FirstOutpostState get state => _state;
  bool get lit => _state == FirstOutpostState.lit;

  /// 在预算内完成。
  bool get withinBudget => lit && _elapsed <= firstOutpostBudgetSeconds;

  /// 当前可选的选项索引：第 2 次答错后只剩正确项和一个干扰项。
  List<int> get visibleOptions {
    final all = List<int>.generate(question.options.length, (i) => i);
    if (_attempts < 2 || lit) return all;
    final wrong = all.firstWhere((i) => i != question.answerIndex);
    return [question.answerIndex, wrong]..sort();
  }

  /// 答错后应高亮的正确选项索引；未答错时为 null。
  int? get revealIndex => !lit && _attempts > 0 ? question.answerIndex : null;

  /// 提交一次作答，[seconds] 为用时。返回是否答对；
  /// 已点亮、选项不可选或越界时不计次数，返回 false。
  bool submit(int chosen, {int seconds = 0}) {
    if (lit || !visibleOptions.contains(chosen)) return false;
    _elapsed += seconds < 0 ? 0 : seconds;
    _attempts++;
    if (chosen == question.answerIndex) {
      _state = FirstOutpostState.lit;
      return true;
    }
    return false;
  }
}
