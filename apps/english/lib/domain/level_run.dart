import 'difficulty_adjuster.dart';
import 'hint_rule.dart';
import 'practice_group_order.dart';
import 'unit.dart';

/// 一次关卡挑战（v0.16 §2.3）。
/// 答错时保留在本题并给出讲解，直到选中正确选项才进入下一题；
/// 得分只统计每题首次作答即正确的题目。
/// 一道题的首次作答结果。
class FirstAnswer {
  const FirstAnswer({
    required this.question,
    required this.correct,
    this.stage = Stage.word,
    this.hintUsed = false,
  });

  final Question question;
  final bool correct;

  /// 题目所在关卡的类型（如 use 为应用题），用于掌握规则的题型筛选。
  final Stage stage;

  /// 该题首次作答时是否用过提示或词卡（提示题不计入 2★，WBS 10.2/10.4）。
  final bool hintUsed;
}

class LevelRun {
  LevelRun(this.level) : _questions = _arranged(level.questions);

  /// 一组出题排序（设计 §5 A5）：同一题型（看图／文字）连续不超过 [maxRun] 题。
  static List<Question> _arranged(List<Question> qs) {
    final byId = {for (final q in qs) q.id: q};
    if (byId.length != qs.length) return List.of(qs);
    return [
      for (final g in arrangeGroup([
        for (final q in qs)
          GroupItem(
            id: q.id,
            form: q.picture != null ? 'picture' : 'text',
            point: q.knowledgePointId ?? q.id,
          ),
      ]))
        byId[g.id]!,
    ];
  }

  final Level level;

  /// 本组题目：原题之后，首次答错的题在组末追加一次「再来一次」（A2，不计分）。
  final List<Question> _questions;
  bool _retryAppended = false;

  /// 原题数；之后的题为「再来一次」。
  int get baseCount => level.questions.length;

  /// 本组总题数（含组末再来一次的题）。
  int get totalCount => _questions.length;

  /// 当前是否在组末「再来一次」。
  bool get inRetry => index >= baseCount && !finished;
  int index = 0;
  int firstTryCorrect = 0;
  final List<Question> missed = [];

  /// 每题的首次作答结果（只记录第一次选择），供掌握记录使用。
  final List<FirstAnswer> firstAnswers = [];
  bool lastCorrect = false;

  /// 难度升降（WBS 10.1）：按知识点记录本关内的难度状态，只依据每题首次作答。
  final Map<String, DifficultyState> difficulty = {};

  /// 当前题所在知识点连续答错 2 题、难度已下调，须附加讲解。
  bool extraExplain = false;

  /// 连错 2 题后的下一题：自动带出提示并给一句鼓励（设计 §6 第 5 条）。
  /// 自动带出的提示不算「用提示」，不影响星级判定。
  bool assistedHint = false;
  int? lastChoice;
  String? feedback;
  bool _wrongOnCurrent = false;

  /// 本题是否用了技能卡（WBS 14.6）。用卡的题目与提示一样，不计入 2★、3★ 的判定，
  /// 但仍计入通过线（1★）。
  bool cardUsedOnCurrent = false;

  /// 本题是否用了提示（WBS 10.2）。用提示的题最多计 1★，不计入 2★、3★ 的判定。
  bool hintUsedOnCurrent = false;

  /// 首次即答对、但用过卡的题数：通过线照算，星级判定里扣除。
  int _cardFirstTryCorrect = 0;

  Question get current => _questions[index];
  bool get finished => index >= _questions.length;

  /// 对当前题使用技能卡。已答对或已用过则无效，返回是否生效。
  bool useSkillCard() {
    if (finished || lastCorrect || cardUsedOnCurrent) return false;
    cardUsedOnCurrent = true;
    return true;
  }

  /// 对当前题使用提示。题目没有提示、已答对或已用过则无效，返回是否生效。
  bool useHint() {
    if (finished || lastCorrect || hintUsedOnCurrent) return false;
    if (current.hint == null) return false;
    hintUsedOnCurrent = true;
    return true;
  }

  /// 作答当前题。返回是否正确。
  bool answer(int choice) {
    final q = current;
    final ok = choice == q.answer;
    lastChoice = choice;
    lastCorrect = ok;
    final retry = index >= baseCount;
    if (retry) {
      // 组末再来一次：只给讲解与反馈，不计分、不入掌握记录。
      _wrongOnCurrent = _wrongOnCurrent || !ok;
      feedback = ok ? '正确！' : q.explanation;
      return ok;
    }
    if (!_wrongOnCurrent) {
      firstAnswers.add(
        FirstAnswer(
          question: q,
          correct: ok,
          stage: level.stage,
          hintUsed: cardUsedOnCurrent || hintUsedOnCurrent,
        ),
      );
      final kp = q.knowledgePointId;
      if (kp != null) {
        final out = adjustDifficulty(
          difficulty[kp] ?? const DifficultyState(difficulty: 3),
          correct: ok,
        );
        difficulty[kp] = out.state;
        extraExplain = out.explain;
      }
    }
    if (ok) {
      if (!_wrongOnCurrent) {
        firstTryCorrect++;
        if (!countsTowardStar(
          correct: true,
          hintUsed: cardUsedOnCurrent || hintUsedOnCurrent,
          targetStar: 2,
        )) {
          _cardFirstTryCorrect++;
        }
      }
      feedback = '正确！';
    } else {
      if (!_wrongOnCurrent) missed.add(q);
      _wrongOnCurrent = true;
      feedback = q.explanation;
    }
    return ok;
  }

  /// 正确后进入下一题。
  void next() {
    if (!lastCorrect) return;
    index++;
    if (index == baseCount && !_retryAppended) {
      _retryAppended = true;
      _questions.addAll(missed);
    }
    assistedHint = extraExplain && !finished && current.hint != null;
    lastCorrect = false;
    lastChoice = null;
    feedback = null;
    _wrongOnCurrent = false;
    cardUsedOnCurrent = false;
    hintUsedOnCurrent = false;
    extraExplain = false;
  }

  double get score =>
      level.questions.isEmpty ? 0 : firstTryCorrect / level.questions.length;

  int get percent => (score * 100).round();

  bool get passed => score >= level.passRate;

  /// 星级：达到通过线为 1 星，80% 以上 2 星，满分 3 星；未通过为 0。
  int get stars {
    if (!passed) return 0;
    final total = level.questions.length;
    final starScore = total == 0
        ? 0.0
        : (firstTryCorrect - _cardFirstTryCorrect) / total;
    if (starScore >= 1) return 3;
    if (starScore >= 0.8) return 2;
    return 1;
  }
}
