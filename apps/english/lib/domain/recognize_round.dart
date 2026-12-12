/// 1★ 认词·看图选词（WBS 8.2，英语-25）：回合逻辑。
///
/// 依据 docs/product/english-recognition-alternatives-v0.1.md 方案 C 与
/// 总监决定（2026-11-24）：静态插图加 3–4 个候选词，每题只出一次，
/// 无倒计时；答对道具渐亮一次，答错高亮正确答案 [wrongRevealMs] 毫秒。
/// 题目沿用选择题结构（图与词来自数据），这里只管回合规则。
library;

import 'choose_question.dart';
import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

enum RecognizeState { waiting, correct, wrong }

class RecognizeRound {
  RecognizeRound(List<ChooseQuestion> bank, {int count = 5})
      : questions = List.unmodifiable(bank.take(count)) {
    _states = List.filled(questions.length, RecognizeState.waiting);
  }

  /// 答错后高亮正确答案的时长（毫秒），低年级阅读速度（总监决定第 3 条）。
  static const int wrongRevealMs = 1500;

  /// 答对时道具渐亮时长（毫秒），只亮一次，不闪烁。
  static const int correctGlowMs = 400;

  final List<ChooseQuestion> questions;
  late final List<RecognizeState> _states;
  int _current = 0;

  /// 上一次答错时应高亮的正确选项索引；答对或未作答为 null。
  int? lastRevealIndex;

  List<RecognizeState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  bool get finished => _current >= questions.length;
  ChooseQuestion? get currentQuestion =>
      finished ? null : questions[_current];
  int get correctCount =>
      _states.where((s) => s == RecognizeState.correct).length;

  /// 过关所需答对数：总数的 2/3 向上取整，至少 1。
  int get needed => questions.isEmpty
      ? 0
      : ((questions.length * 2 + 2) ~/ 3).clamp(1, questions.length);

  bool get passed =>
      finished && questions.isNotEmpty && correctCount >= needed;

  /// 提交所选索引；未选或越界（invalid）不作答、不推进。每题只作答一次。
  JudgeVerdict submit(int? chosen) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final j = judgeChoose(
      answerIndex: q.answerIndex,
      chosen: chosen,
      optionCount: q.options.length,
    );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    final ok = j.verdict == JudgeVerdict.correct;
    _states[_current] = ok ? RecognizeState.correct : RecognizeState.wrong;
    lastRevealIndex = ok ? null : q.answerIndex;
    _current++;
    return j.verdict;
  }
}
