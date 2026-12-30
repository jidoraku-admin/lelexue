import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

import '../domain/kp_codes.dart';
import '../domain/lesson_catalog.dart';
import '../domain/practice_mastery.dart';
import 'english_settlement.dart';
import 'lesson_play_games.dart';

/// 练一练里的一关：对应课内练的一个步骤（认读/听选/补全对话/本课小测）和它用的玩法。
class PracticeStage {
  const PracticeStage({
    required this.step,
    required this.gameId,
    this.alsoSteps = const [],
  });
  final LessonStep step;
  final String gameId;

  /// 同一课里用同一个玩法的其他步骤（如第 1 课认读、听选都是词卡拖拼）：只玩一关，成绩同时记给它们。
  final List<LessonStep> alsoSteps;

  /// 这一关覆盖的全部步骤（先主步骤，再合并进来的）。
  List<LessonStep> get allSteps => [step, ...alsoSteps];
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
  // 同一课里两个步骤用同一个玩法时只出一关（重玩复验：第 1 课认读、听选都是词卡拖拼，
  // 做完 7 题又从第 1 题再来一遍）；后一个步骤并给前一关，成绩一起记。
  final out = <PracticeStage>[];
  for (final s in lesson.steps) {
    if (!kinds.contains(s.kind)) continue;
    final id =
        stepGamesByLesson[lesson.number]?[s.kind.name] ??
        stepGames[s.kind.name];
    if (id == null || known[id] == null || unavailable.contains(id)) continue;
    final at = out.indexWhere((e) => e.gameId == id);
    if (at >= 0) {
      out[at] = PracticeStage(
        step: out[at].step,
        gameId: id,
        alsoSteps: [...out[at].alsoSteps, s],
      );
    } else {
      out.add(PracticeStage(step: s, gameId: id));
    }
  }
  return out;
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
    this.codes,
    this.unitCode,
  });

  /// 词句→知识点映射；给出时总结算页按知识点列「本课学会/还要再练」（EN-T-802）。
  final KpCodes? codes;
  final String? unitCode;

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

  /// 刚玩完、还没进下一关的这一关的成绩：先给一页本关结算（星级），再走下一关。
  GameOutcome? _stageResult;

  Future<void> _finishStage(GameOutcome o) async {
    final stage = widget.stages[_index];
    _outcomes.add(o);
    await widget.onStage(stage, o);
    if (!mounted) return;
    setState(() {
      if (_index + 1 < widget.stages.length) {
        _stageResult = o; // 中间的关：先出本关结算
      } else {
        _index++; // 最后一关：直接出总结算
      }
    });
  }

  void _nextStage() => setState(() {
    _stageResult = null;
    _index++;
  });

  void _replayStage() => setState(() {
    if (_outcomes.isNotEmpty) _outcomes.removeLast();
    _stageResult = null;
    _round++;
  });

  void _again() => setState(() {
    _outcomes.clear();
    _stageResult = null;
    _index = 0;
    _round++;
  });

  Widget? _pointSummary() {
    final codes = widget.codes;
    if (codes == null) return null;
    final points = summarizePoints(
      [for (final o in _outcomes) ...o.items],
      codes,
      unit: widget.unitCode == null ? null : kpUnitOf(widget.unitCode!),
    );
    if (points.isEmpty) return null;
    final done = [
      for (final p in points)
        if (p.learned) p.name,
    ];
    final more = [
      for (final p in points)
        if (!p.learned) p.name,
    ];
    return Column(
      key: const ValueKey('practice-point-summary'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (done.isNotEmpty) Text('本课学会：${done.join('、')}'),
        if (more.isNotEmpty) Text('还要再练：${more.join('、')}，下次接着来'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sr = _stageResult;
    if (sr != null && _index < widget.stages.length) {
      return EnglishSettlement(
        key: ValueKey<String>('practice-stage-result-$_index'),
        firstTryCorrect: sr.firstTryCorrect,
        total: sr.total,
        learned: sr.learned,
        replayLabel: '再玩本关',
        onReplay: _replayStage,
        onNext: _nextStage,
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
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
      summary: _pointSummary(),
      onReplay: _again,
      onBack: () => Navigator.of(context).maybePop(),
    );
  }
}
