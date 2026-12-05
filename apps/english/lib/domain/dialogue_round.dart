/// 对话分支（WBS 8.5，英语-28）：「Let's talk」玩法的回合逻辑。
///
/// 依据 docs/product/english-mechanic-classification.md：对话分支引擎可抽取，
/// 对话内容属 Unit 1 剧情（单元专属）。每个回合是一句对话的空位，
/// 学生选一句回应：选对则对话顺利进入下一句；选错则对方没听懂，
/// 可再选，每句最多 [DialogueRound.maxAttempts] 次，用完次数则
/// 这一句走入「岔路」（不扣分），对话继续。
/// 顺利句数达到 [DialogueRound.turnsNeeded] 时本轮聊天成功。
library;

import 'dialogue_question.dart';
import 'judge_complete_dialogue.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;

enum DialogueTurnState { waiting, smooth, detour }

class DialogueRound {
  DialogueRound(
    List<DialogueQuestion> bank, {
    int turns = 3,
    this.maxAttempts = 2,
  }) : questions = List.unmodifiable(bank.take(turns)) {
    _states = List.filled(questions.length, DialogueTurnState.waiting);
  }

  final List<DialogueQuestion> questions;
  final int maxAttempts;
  late final List<DialogueTurnState> _states;
  int _current = 0;
  int _attempts = 0;

  List<DialogueTurnState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  bool get finished => _current >= questions.length;
  DialogueQuestion? get currentQuestion =>
      finished ? null : questions[_current];
  int get smoothCount =>
      _states.where((s) => s == DialogueTurnState.smooth).length;

  /// 需顺利的句数：总数的 2/3 向上取整，至少 1。
  int get turnsNeeded => questions.isEmpty
      ? 0
      : ((questions.length * 2 + 2) ~/ 3).clamp(1, questions.length);

  /// 本轮是否成功（回合结束且顺利句数达标）。
  bool get succeeded =>
      finished && questions.isNotEmpty && smoothCount >= turnsNeeded;

  /// 提交当前句所选的选项索引；未选（invalid）不消耗次数。
  /// 题目星级不是 2、3 时判 invalid，该句不会推进。
  JudgeVerdict submit(int? chosen) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final j = judgeCompleteDialogue(
      answerIndex: q.answerIndex,
      chosen: chosen,
      optionCount: q.options.length,
      level: q.level,
    );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    if (j.verdict == JudgeVerdict.correct) {
      _states[_current] = DialogueTurnState.smooth;
      _advance();
    } else if (++_attempts >= maxAttempts) {
      _states[_current] = DialogueTurnState.detour;
      _advance();
    }
    return j.verdict;
  }

  void _advance() {
    _current++;
    _attempts = 0;
  }
}
