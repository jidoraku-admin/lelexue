import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

import '../domain/lesson_catalog.dart';
import 'english_settlement.dart';
import 'lesson_play_games.dart';

/// 练一练里的一关：对应课内练的一个步骤（认读/听选/补全对话/本课小测）和它用的玩法。
class PracticeStage {
  const PracticeStage({required this.step, required this.gameId});
  final LessonStep step;
  final String gameId;
}

/// 哪些步骤并进练一练：认读、听选、补全对话、本课小测里，有动手玩法且可玩的。
/// 其余步骤（句型、运用，或玩法不可用而退回题目页的）仍保留各自的按钮。
List<PracticeStage> practiceStagesOf(
  Lesson lesson, {
  required Map<String, String> stepGames,
  required Map<int, Map<String, String>> stepGamesByLesson,
  required Set<String> unavailable,
  Map<String, Object?>? builders,
}) {
  const kinds = {
    LessonStepKind.word,
    LessonStepKind.listen,
    LessonStepKind.dialogue,
    LessonStepKind.quiz,
  };
  final known = builders ?? lessonEmbeddedBuilders;
  return [
    for (final s in lesson.steps)
      if (kinds.contains(s.kind))
        if ((stepGamesByLesson[lesson.number]?[s.kind.name] ??
                stepGames[s.kind.name])
            case final id?)
          if (known[id] != null && !unavailable.contains(id))
            PracticeStage(step: s, gameId: id),
  ];
}

/// 练一练（EN-T-494）：把课内练的认读、听选、补全对话、本课小测并成一个入口，
/// 依次玩完各关，只在最后给一次结算；每关结束就回写它原来那一步的星级，中途退出不丢已玩的关。
class LessonPracticePage extends StatefulWidget {
  const LessonPracticePage({
    super.key,
    required this.assetPath,
    required this.lesson,
    required this.stages,
    required this.onStage,
    this.startAt = 0,
    this.builders,
  });

  final String assetPath;
  final int lesson;
  final List<PracticeStage> stages;
  final int startAt;

  /// 测试可换玩法构造；默认用 [lessonEmbeddedBuilders]。
  final Map<
    String,
    Widget Function(String assetPath, int lesson, void Function(GameOutcome))
  >?
  builders;

  /// 每关结束时回调（回写该步骤星级）。
  final Future<void> Function(PracticeStage stage, GameOutcome outcome) onStage;

  @override
  State<LessonPracticePage> createState() => _LessonPracticePageState();
}

class _LessonPracticePageState extends State<LessonPracticePage> {
  late int _index = widget.startAt.clamp(0, widget.stages.length - 1);
  final List<GameOutcome> _outcomes = [];
  int _round = 0;

  Future<void> _finishStage(GameOutcome o) async {
    final stage = widget.stages[_index];
    _outcomes.add(o);
    await widget.onStage(stage, o);
    if (!mounted) return;
    setState(() => _index++);
  }

  void _again() => setState(() {
    _outcomes.clear();
    _index = 0;
    _round++;
  });

  @override
  Widget build(BuildContext context) {
    if (_index < widget.stages.length) {
      final stage = widget.stages[_index];
      final build = (widget.builders ?? lessonEmbeddedBuilders)[stage.gameId]!;
      return KeyedSubtree(
        key: ValueKey<String>('practice-stage-$_round-$_index'),
        child: build(widget.assetPath, widget.lesson, _finishStage),
      );
    }
    var first = 0;
    var total = 0;
    final learned = <SettlementLearnedItem>[];
    final seen = <String>{};
    for (final o in _outcomes) {
      first += o.firstTryCorrect;
      total += o.total;
      for (final l in o.learned) {
        if (seen.add(l.title)) learned.add(l);
      }
    }
    return EnglishSettlement(
      key: const ValueKey<String>('practice-result'),
      firstTryCorrect: first,
      total: total,
      learned: learned,
      replayLabel: '再练一次',
      onReplay: _again,
      onBack: () => Navigator.of(context).maybePop(),
    );
  }
}
