// R10 单元考场（MA-61）：把第 1 单元「连续 4 题」的硬取法改为按数据里的抽样规则取。
// 外壳用共通 LunxueHall（S-63-d），本文件只做抽样、通过判定与结果页温习提示。
// 不计时、不排名；失败可重修，不掉级、不丢装备；通过时回调 math.exam.passed，由共通规则表消费。
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../mastery/mastery_tracker.dart';
import '../unit01/judge.dart' show isValidKnowledgePointId;
import 'final_map.dart' show PlayKind;

/// 通过事件名（由共通 S-62-c 规则表消费，本册只发事件）。
const String examPassedEventName = 'math.exam.passed';

class ExamPick {
  const ExamPick({
    required this.knowledgePoint,
    required this.source,
    required this.count,
    required this.itemFrom,
    required this.itemTo,
  });
  final String knowledgePoint;
  final PlayKind source;
  final int count;

  /// 该知识点题库内可抽的题序范围 [itemFrom, itemTo)。
  final int itemFrom;
  final int itemTo;
}

class ExamSpec {
  const ExamSpec({
    required this.unitId,
    required this.picks,
    required this.passThreshold,
    required this.recapHint,
  });
  final String unitId;
  final List<ExamPick> picks;
  final double passThreshold;
  final String recapHint;

  int get total => picks.fold(0, (s, p) => s + p.count);
}

class ExamQuestionRef {
  const ExamQuestionRef({
    required this.knowledgePoint,
    required this.source,
    required this.itemIndex,
  });
  final String knowledgePoint;
  final PlayKind source;
  final int itemIndex;

  @override
  bool operator ==(Object other) =>
      other is ExamQuestionRef &&
      other.knowledgePoint == knowledgePoint &&
      other.source == source &&
      other.itemIndex == itemIndex;

  @override
  int get hashCode => Object.hash(knowledgePoint, source, itemIndex);
}

/// 解析考场规则；任何不合法的数据都抛 [FormatException]。
List<ExamSpec> parseExamSpecs(String source) {
  final Object? root;
  try {
    root = jsonDecode(source);
  } on FormatException catch (e) {
    throw FormatException('考场数据不是合法 JSON：${e.message}');
  }
  if (root is! Map<String, dynamic> || root['units'] is! List) {
    throw const FormatException('考场数据缺少 units 列表');
  }
  final seen = <String>{};
  final out = <ExamSpec>[];
  for (final u in root['units'] as List) {
    if (u is! Map<String, dynamic>) {
      throw const FormatException('unit 必须是对象');
    }
    final id = u['unitId'];
    if (id is! String || id.isEmpty || !seen.add(id)) {
      throw FormatException('unitId 缺失或重复：$id');
    }
    final th = u['passThreshold'];
    if (th is! num || th <= 0 || th > 1) {
      throw FormatException('passThreshold 须在 (0,1]：$id');
    }
    final hint = u['recapHint'];
    if (hint is! String || hint.isEmpty) {
      throw FormatException('recapHint 缺失：$id');
    }
    final rawPicks = u['picks'];
    if (rawPicks is! List || rawPicks.isEmpty) {
      throw FormatException('picks 不能为空：$id');
    }
    final picks = <ExamPick>[];
    for (final e in rawPicks) {
      if (e is! Map<String, dynamic>) {
        throw FormatException('pick 必须是对象：$id');
      }
      final kp = e['knowledgePoint'];
      if (kp is! String || !isValidKnowledgePointId(kp)) {
        throw FormatException('知识点编号不合法：$kp');
      }
      final play = PlayKind.values.where((p) => p.name == e['source']);
      if (play.isEmpty) throw FormatException('引用不存在的玩法：${e['source']}');
      final count = e['count'];
      final from = e['itemFrom'];
      final to = e['itemTo'];
      if (from is! int || to is! int || from < 0 || to <= from) {
        throw FormatException('题范围不合法：$kp');
      }
      if (count is! int || count < 1) {
        throw FormatException('count 必须是正整数：$kp');
      }
      if (count > to - from) {
        throw FormatException('count 超出该知识点题库量：$kp');
      }
      picks.add(
        ExamPick(
          knowledgePoint: kp,
          source: play.first,
          count: count,
          itemFrom: from,
          itemTo: to,
        ),
      );
    }
    out.add(
      ExamSpec(
        unitId: id,
        picks: picks,
        passThreshold: th.toDouble(),
        recapHint: hint,
      ),
    );
  }
  return out;
}

/// 抽样（纯函数）：每个 pick 在题序范围内不重复抽 count 题；同种子结果相同。
/// count 超过范围时抛 [FormatException]。
List<ExamQuestionRef> sampleExam(ExamSpec spec, Random rng) {
  final out = <ExamQuestionRef>[];
  for (final p in spec.picks) {
    final size = p.itemTo - p.itemFrom;
    if (p.count > size) {
      throw FormatException('count 超出该知识点题库量：${p.knowledgePoint}');
    }
    final pool = List<int>.generate(size, (i) => p.itemFrom + i)..shuffle(rng);
    for (final i in pool.take(p.count)) {
      out.add(
        ExamQuestionRef(
          knowledgePoint: p.knowledgePoint,
          source: p.source,
          itemIndex: i,
        ),
      );
    }
  }
  return out;
}

/// 通过线：答对数 >= ceil(total × threshold)，与共通外壳一致。
int examPassLine(ExamSpec spec) =>
    lunxuePassLine(spec.total, spec.passThreshold);

/// 单元考场页：套共通 LunxueHall；「重修」换一批题，不扣分。
class ExamHallPage extends StatefulWidget {
  const ExamHallPage({
    super.key,
    required this.spec,
    required this.questionBuilder,
    this.tracker,
    this.kpNames = const {},
    this.seed,
    this.examinerName = '书院先生',
    this.onPassed,
  });
  final ExamSpec spec;

  /// 画一道题；答完回报对错（操作玩法与选择题都走这里）。
  final Widget Function(
    BuildContext context,
    ExamQuestionRef q,
    ValueChanged<bool> onAnswered,
  )
  questionBuilder;
  final MasteryTracker? tracker;
  final Map<String, String> kpNames;
  final int? seed;
  final String examinerName;

  /// 通过时回调事件名（math.exam.passed）与单元 id，由调用方上报。
  final void Function(String event, String unitId)? onPassed;

  @override
  State<ExamHallPage> createState() => _ExamHallPageState();
}

class _ExamHallPageState extends State<ExamHallPage> {
  int _round = 0;
  late List<ExamQuestionRef> _qs = _sample();

  List<ExamQuestionRef> _sample() => sampleExam(
    widget.spec,
    Random(widget.seed == null ? null : widget.seed! + _round),
  );

  void _retake() => setState(() {
    _round++;
    _qs = _sample();
  });

  @override
  Widget build(BuildContext context) {
    return LunxueHall(
      key: ValueKey('exam-round-$_round'),
      items: [
        for (final q in _qs)
          LunxueItem(
            id: '${q.knowledgePoint}#${q.itemIndex}',
            knowledgePointId: q.knowledgePoint,
            builder: (c, done) => widget.questionBuilder(c, q, (ok) {
              widget.tracker?.record(q.knowledgePoint, ok);
              done(ok);
            }),
          ),
      ],
      passRatio: widget.spec.passThreshold,
      examinerName: widget.examinerName,
      kpNames: widget.kpNames,
      onRetake: _retake,
      onFinished: (r) {
        if (r.passed) widget.onPassed?.call(examPassedEventName, widget.spec.unitId);
      },
    );
  }
}
