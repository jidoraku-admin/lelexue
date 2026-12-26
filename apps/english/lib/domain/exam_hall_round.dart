import 'package:shared/game_kit/engines.dart' as kit;

import 'listen_place_round.dart';
import 'sentence_blocks_round.dart';
import 'word_drag_round.dart';

/// 考场的一式：把 R1 拼词、R2 拼句、R3 摆放的 Round 包成同一个接口。
abstract class ExamStage {
  /// 数据里的任务类型：word_drag / sentence_blocks / listen_place。
  String get kind;

  /// 「回去温习哪一式」的名字。
  String get move;
  int get index;
  int get total;
  bool get itemDone;
  bool get isFinished;
  int get totalWrong;

  /// 这一式是否一路没错、也没靠看字（星级用）。
  bool get cleanFirstTry => totalWrong == 0;

  /// 一次答对（没错、没靠看字）的题数，结算按题数算。
  int get cleanItems => (total - totalWrong).clamp(0, total);
  bool get justSimplified;
  kit.DragBuildEngine get engine;
  List<String> get learnedNames;

  /// 记录一次提交的结果，返回是否做对。
  bool noteResult(bool completed);
  void next();
}

class WordDragStage extends ExamStage {
  WordDragStage(this.round);
  final WordDragRound round;
  @override
  String get kind => 'word_drag';
  @override
  String get move => '词卡拖拼';
  @override
  int get index => round.index;
  @override
  int get total => round.total;
  @override
  bool get itemDone => round.wordDone;
  @override
  bool get isFinished => round.isFinished;
  @override
  int get totalWrong => round.totalWrong;
  @override
  bool get justSimplified => round.justSimplified;
  @override
  kit.DragBuildEngine get engine => round.engine;
  @override
  List<String> get learnedNames => [for (final w in round.learned) w.word];
  @override
  bool noteResult(bool completed) => round.noteResult(completed);
  @override
  void next() => round.next();
}

class SentenceBlocksStage extends ExamStage {
  SentenceBlocksStage(this.round);
  final SentenceBlocksRound round;
  @override
  String get kind => 'sentence_blocks';
  @override
  String get move => '句子积木';
  @override
  int get index => round.index;
  @override
  int get total => round.total;
  @override
  bool get itemDone => round.itemDone;
  @override
  bool get isFinished => round.isFinished;
  @override
  int get totalWrong => round.totalWrong;
  @override
  bool get justSimplified => round.justSimplified;
  @override
  kit.DragBuildEngine get engine => round.engine;
  @override
  List<String> get learnedNames => [for (final s in round.learned) s.sentence];
  @override
  bool noteResult(bool completed) => round.noteResult(completed);
  @override
  void next() => round.next();
}

class ListenPlaceStage extends ExamStage {
  ListenPlaceStage(this.round);
  final ListenPlaceRound round;
  @override
  String get kind => 'listen_place';
  @override
  String get move => '听音摆放';
  @override
  int get index => round.index;
  @override
  int get total => round.total;
  @override
  bool get itemDone => round.itemDone;
  @override
  bool get isFinished => round.isFinished;
  @override
  int get totalWrong => round.totalWrong;
  @override
  bool get cleanFirstTry => round.totalWrong == 0 && round.textAssists == 0;
  @override
  int get cleanItems =>
      (total - round.totalWrong - round.textAssists).clamp(0, total);
  @override
  bool get justSimplified => round.justSimplified;
  @override
  kit.DragBuildEngine get engine => round.engine;
  @override
  List<String> get learnedNames => [for (final i in round.learned) i.item];
  @override
  bool noteResult(bool completed) => round.noteResult(completed);
  @override
  void next() => round.next();
}

/// 考场切磋一局（R11）：纯 Dart。按顺序过本单元的几「式」（拼词、拼句、摆放），
/// 每式沿用各自 Round 的判定：拼错可重来、不扣分、连续错 2 次自动降档。
/// 全部做完后结算：每式累计出错少于 [weakAt] 次即「过式」；
/// 各式都过式得一页古籍，否则列出要「回去温习」的式，重修再考。无计时、无排名。
class ExamHallRound {
  ExamHallRound({
    required List<ExamStage> stages,
    this.examiner = '',
    this.scrollTitle = '',
    this.scrollText = '',
  }) : stages = List.unmodifiable(stages) {
    if (stages.isEmpty) throw ArgumentError('至少一式');
  }

  /// 某一式累计出错达到该次数，算没过这一式。
  static const int weakAt = 3;

  final List<ExamStage> stages;
  final String examiner;
  final String scrollTitle;
  final String scrollText;

  int stageIndex = 0;

  ExamStage get stage => stages[stageIndex];
  int get stageCount => stages.length;
  bool get stageDone => stage.isFinished;
  bool get isFinished => stageIndex >= stages.length - 1 && stageDone;

  /// 进入下一式；当前式没做完或已是最后一式则无变化。
  void nextStage() {
    if (!stageDone || stageIndex >= stages.length - 1) return;
    stageIndex++;
  }

  /// 没过的式（出错达到 [weakAt] 次）。
  List<ExamStage> get weakStages => [
    for (final s in stages)
      if (s.totalWrong >= weakAt) s,
  ];

  /// 全部做完且各式都过式。
  bool get passed => isFinished && weakStages.isEmpty;

  /// 「回去温习哪一式」。
  List<String> get reviewMoves => [for (final s in weakStages) s.move];

  /// 本局学会的内容（去重，保序）。
  List<String> get learned =>
      <String>{for (final s in stages) ...s.learnedNames}.toList();
}
