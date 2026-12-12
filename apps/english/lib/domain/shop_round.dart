/// 商店交易（WBS 8.4，英语-27）：语境 2★ 玩法的回合逻辑。
///
/// 依据 docs/product/english-mechanic-classification.md：在场景中用正确的词
/// 和店员交易，由语境选词题（选择题）驱动。每笔交易一道题，
/// 每笔最多选 [ShopRound.maxAttempts] 次，选对即成交；
/// 用完次数则交易告吹，不扣分，继续下一笔。
/// 成交数达到 [ShopRound.dealsNeeded] 时本轮买卖成功。
/// 场景、道具与货币属 Unit 1 剧情（单元专属），这里只管回合规则。
library;

import 'choose_question.dart';
import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

enum ShopDealState { waiting, done, failed }

class ShopRound {
  ShopRound(
    List<ChooseQuestion> bank, {
    int deals = 3,
    this.maxAttempts = 2,
  }) : questions = List.unmodifiable(bank.take(deals)) {
    _states = List.filled(questions.length, ShopDealState.waiting);
  }

  final List<ChooseQuestion> questions;
  final int maxAttempts;
  late final List<ShopDealState> _states;
  int _current = 0;
  int _attempts = 0;

  List<ShopDealState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  bool get finished => _current >= questions.length;
  ChooseQuestion? get currentQuestion =>
      finished ? null : questions[_current];
  int get doneCount => _states.where((s) => s == ShopDealState.done).length;

  /// 需成交的笔数：总数的 2/3 向上取整，至少 1。
  int get dealsNeeded => questions.isEmpty
      ? 0
      : ((questions.length * 2 + 2) ~/ 3).clamp(1, questions.length);

  /// 本轮是否成功（回合结束且成交数达标）。
  bool get succeeded =>
      finished && questions.isNotEmpty && doneCount >= dealsNeeded;

  /// 提交当前交易所选的选项索引；未选（invalid）不消耗次数。
  JudgeVerdict submit(int? chosen) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final j = judgeChoose(
      answerIndex: q.answerIndex,
      chosen: chosen,
      optionCount: q.options.length,
    );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    if (j.verdict == JudgeVerdict.correct) {
      _states[_current] = ShopDealState.done;
      _advance();
    } else if (++_attempts >= maxAttempts) {
      _states[_current] = ShopDealState.failed;
      _advance();
    }
    return j.verdict;
  }

  void _advance() {
    _current++;
    _attempts = 0;
  }
}
