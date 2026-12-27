/// 机关门（WBS 8.3，英语-26）：句型 2★ 玩法的回合逻辑。
///
/// 依据 docs/product/english-mechanic-classification.md：句型填空或排序，
/// 由句型数据（句型转换题）驱动。每个守卫一道 2★ 句型转换题，
/// 每道题最多答 [GateRound.maxAttempts] 次，答对即放行；
/// 用完次数则守卫拦下，不扣分，继续下一位。
/// 通过的守卫数达到 [GateRound.passNeeded] 时门打开。
library;

import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;
import 'judge_transform.dart';
import 'transform_question.dart';

enum GateGuardState { waiting, passed, blocked }

class GateRound {
  GateRound(
    List<TransformQuestion> bank, {
    int guards = 3,
    this.maxAttempts = 2,
  }) : questions = List.unmodifiable(
         bank.where((q) => q.level == 2).take(guards),
       ) {
    _states = List.filled(questions.length, GateGuardState.waiting);
  }

  final List<TransformQuestion> questions;
  final int maxAttempts;
  late final List<GateGuardState> _states;
  int _current = 0;
  int _attempts = 0;

  List<GateGuardState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  bool get finished => _current >= questions.length;
  TransformQuestion? get currentQuestion =>
      finished ? null : questions[_current];
  int get passedCount =>
      _states.where((s) => s == GateGuardState.passed).length;

  /// 一次就答对而放行的守卫数（错过再对的不算），结算星级按它算。
  int get firstTryCount => _firstTry;
  int _firstTry = 0;

  /// 需通过的守卫数：总数的 2/3 向上取整，至少 1。
  int get passNeeded => questions.isEmpty
      ? 0
      : ((questions.length * 2 + 2) ~/ 3).clamp(1, questions.length);

  /// 门是否已打开（回合结束且通过数达标）。
  bool get gateOpen =>
      finished && questions.isNotEmpty && passedCount >= passNeeded;

  /// 提交当前守卫的答案：文本型传 [text]，排序型传 [chosen]。
  /// 未作答（invalid）不消耗次数；返回判定结果。
  JudgeVerdict submit({String? text, List<String> chosen = const []}) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final ChooseJudgement j = q.isSequence
        ? judgeTransformSequence(
            order: q.order!,
            chosen: chosen,
            level: q.level,
          )
        : judgeTransformText(
            accepted: q.accepted!,
            input: text,
            level: q.level,
          );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    if (j.verdict == JudgeVerdict.correct) {
      _states[_current] = GateGuardState.passed;
      if (_attempts == 0) _firstTry++;
      _advance();
    } else if (++_attempts >= maxAttempts) {
      _states[_current] = GateGuardState.blocked;
      _advance();
    }
    return j.verdict;
  }

  void _advance() {
    _current++;
    _attempts = 0;
  }
}
