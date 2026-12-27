/// 寻宝配对（WBS 8.6，英语-29）：「听音找图」玩法的回合逻辑。
///
/// 依据 docs/product/english-mechanic-classification.md：听音与图由数据提供，
/// 依赖 9.6 播放控制。每处宝藏播放一段音频，学生选出对应的图（选项）：
/// 选对则找到宝藏；选错可再选，每处最多 [TreasureRound.maxAttempts] 次，
/// 用完则宝藏错过（不扣分），继续下一处。播放次数由 [ListeningPlayer]
/// 控制，换处时重置。找到数达到 [TreasureRound.treasuresNeeded] 时本轮成功。
library;

import 'dart:math';

import 'judge_listen_choose.dart';
import 'listen_choose_question.dart';
import 'listening_player.dart';

enum TreasureState { hidden, found, missed }

class TreasureRound {
  TreasureRound(
    List<ListenChooseQuestion> bank, {
    int spots = 3,
    this.maxAttempts = 2,
    ListeningPlayer? player,
    int? seed,
  }) : questions = List.unmodifiable(
         // 给了 seed 就先打乱题库再取，每局出的宝藏不同（EN-T-608）；不给则保持题库原顺序。
         // 同一局里答案相同的题只留一道（EN-T-620：不会连考两次「白色」）。
         _pick(seed == null ? bank : ([...bank]..shuffle(Random(seed))), spots),
       ),
       player = player ?? ListeningPlayer() {
    _states = List.filled(questions.length, TreasureState.hidden);
  }

  static List<ListenChooseQuestion> _pick(
    List<ListenChooseQuestion> ordered,
    int spots,
  ) {
    final seen = <String>{};
    final picked = <ListenChooseQuestion>[];
    final rest = <ListenChooseQuestion>[];
    for (final q in ordered) {
      final a = q.answerIndex >= 0 && q.answerIndex < q.options.length
          ? q.options[q.answerIndex]
          : q.id;
      (seen.add(a) ? picked : rest).add(q);
    }
    // 不同答案不够凑满格数时，才用答案重复的题补。
    return [...picked, ...rest].take(spots).toList();
  }

  final List<ListenChooseQuestion> questions;
  final int maxAttempts;
  final ListeningPlayer player;
  late final List<TreasureState> _states;
  int _current = 0;
  int _attempts = 0;

  List<TreasureState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  bool get finished => !_states.contains(TreasureState.hidden);
  ListenChooseQuestion? get currentQuestion =>
      finished ? null : questions[_current];
  int get foundCount => _states.where((s) => s == TreasureState.found).length;

  /// 需找到的宝藏数：总数的 2/3 向上取整，至少 1。
  int get treasuresNeeded => questions.isEmpty
      ? 0
      : ((questions.length * 2 + 2) ~/ 3).clamp(1, questions.length);

  bool get succeeded =>
      finished && questions.isNotEmpty && foundCount >= treasuresNeeded;

  /// 播放当前宝藏的音频；返回要播放的音频键，次数用完或已结束返回 null。
  String? play() {
    final q = currentQuestion;
    if (q == null || !player.tryPlay()) return null;
    return q.audio;
  }

  /// 提交所选图的索引；未选或题目不合格（invalid）不消耗次数、不推进。
  JudgeVerdict submit(int? chosen) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final j = judgeListenChoose(
      answerIndex: q.answerIndex,
      chosen: chosen,
      optionCount: q.options.length,
      hasAudio: q.audio.isNotEmpty,
    );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    if (j.verdict == JudgeVerdict.correct) {
      _states[_current] = TreasureState.found;
      _advance();
    } else if (++_attempts >= maxAttempts) {
      _states[_current] = TreasureState.missed;
      _advance();
    }
    return j.verdict;
  }

  /// 挖宝格（EN-T-392⑥）：玩家自选要挖的格子；只能挖还没挖过的格，换格重置尝试与播放次数。
  bool selectSpot(int index) {
    if (index < 0 ||
        index >= _states.length ||
        _states[index] != TreasureState.hidden) {
      return false;
    }
    if (index != _current) {
      _current = index;
      _attempts = 0;
      player.resetForNextQuestion();
    }
    return true;
  }

  void _advance() {
    _attempts = 0;
    player.resetForNextQuestion();
    final after = _states.indexOf(TreasureState.hidden, _current);
    final any = _states.indexOf(TreasureState.hidden);
    _current = after >= 0 ? after : (any >= 0 ? any : questions.length);
  }
}
