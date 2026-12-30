// 第 7 单元 R7 期末闯关地图（MA-61）。
// 按薄弱点从前六单元已有玩法里抽 3–5 个小关串成一张图，不新写题；地图本身不判，只记各小关结果。
// 无倒计时、无排名；小关没过只说「再来一次」，不扣分；一次走完只发一次结业事件。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback/math_feedback.dart';
import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import '../unit01/judge.dart' show isValidKnowledgePointId;

/// 前六单元已落地的操作玩法。
enum PlayKind {
  occlusion,
  net,
  expr,
  ruler,
  placeValue,
  findAngle,
  fractionOps,

  /// 选择题（考场里只作小检查，R10）。
  choice,
}

/// 结业事件名（由共通 S-62-c 规则表消费，本册只发事件）。
const String finalMapEventName = 'math.final.volume_done';

class MapStageCandidate {
  const MapStageCandidate({
    required this.id,
    required this.play,
    required this.knowledgePointId,
    required this.itemFrom,
    required this.itemTo,
  });
  final String id;
  final PlayKind play;
  final String knowledgePointId;
  final int itemFrom;
  final int itemTo;
}

class MapStage {
  const MapStage({
    required this.id,
    required this.sourcePage,
    required this.knowledgePointId,
    required this.itemFrom,
    required this.itemTo,
  });
  final String id;
  final PlayKind sourcePage;
  final String knowledgePointId;
  final int itemFrom;
  final int itemTo;
}

class FinalMapSpec {
  const FinalMapSpec({required this.stageCount, required this.candidates});
  final int stageCount;
  final List<MapStageCandidate> candidates;
}

FinalMapSpec parseFinalMapSpec(String source) {
  final Object? root;
  try {
    root = jsonDecode(source);
  } on FormatException catch (e) {
    throw FormatException('地图数据不是合法 JSON：${e.message}');
  }
  if (root is! Map<String, dynamic>) {
    throw const FormatException('地图数据根节点必须是对象');
  }
  final count = root['stageCount'] ?? 4;
  if (count is! int || count < 3 || count > 5) {
    throw const FormatException('stageCount 必须是 3–5 的整数');
  }
  final raw = root['candidates'];
  if (raw is! List || raw.length < count) {
    throw const FormatException('candidates 数量不足 stageCount');
  }
  final ids = <String>{};
  final out = <MapStageCandidate>[];
  for (final e in raw) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('candidate 必须是对象');
    }
    final id = e['id'];
    if (id is! String || id.isEmpty || !ids.add(id)) {
      throw FormatException('candidate id 缺失或重复：$id');
    }
    final play = PlayKind.values.where((p) => p.name == e['play']);
    if (play.isEmpty) throw FormatException('引用不存在的玩法：${e['play']}');
    final kp = e['knowledgePoint'];
    if (kp is! String || !isValidKnowledgePointId(kp)) {
      throw FormatException('知识点编号不合法：$kp');
    }
    final from = e['itemFrom'];
    final to = e['itemTo'];
    if (from is! int || to is! int || from < 0 || to <= from) {
      throw FormatException('题范围不合法：$id');
    }
    out.add(
      MapStageCandidate(
        id: id,
        play: play.first,
        knowledgePointId: kp,
        itemFrom: from,
        itemTo: to,
      ),
    );
  }
  return FinalMapSpec(stageCount: count, candidates: out);
}

/// 按薄弱点挑小关（纯函数）：没作答过的知识点视为中等，正确率低的排前；
/// 同分按候选在数据里的顺序，输出稳定。同一玩法最多取一关。
List<MapStage> pickStages(
  MasteryTracker tracker,
  List<MapStageCandidate> candidates, {
  int count = 4,
}) {
  double score(MapStageCandidate c) {
    final n = tracker.attemptsOf(c.knowledgePointId);
    if (n == 0) return 0.5;
    return tracker.correctOf(c.knowledgePointId) / n;
  }

  final order = List<int>.generate(candidates.length, (i) => i)
    ..sort((a, b) {
      final d = score(candidates[a]).compareTo(score(candidates[b]));
      return d != 0 ? d : a.compareTo(b);
    });
  final seen = <PlayKind>{};
  final out = <MapStage>[];
  for (final i in order) {
    final c = candidates[i];
    if (!seen.add(c.play)) continue;
    out.add(
      MapStage(
        id: c.id,
        sourcePage: c.play,
        knowledgePointId: c.knowledgePointId,
        itemFrom: c.itemFrom,
        itemTo: c.itemTo,
      ),
    );
    if (out.length >= count) break;
  }
  return out;
}

/// 地图页：只存已过的关。小关由 [stageBuilder] 提供（各玩法页），
/// 小关页完成后调用 `onDone(passed)` 回到地图。
class FinalMapPage extends StatefulWidget {
  const FinalMapPage({
    super.key,
    required this.stages,
    required this.stageBuilder,
    this.onVolumeDone,
    this.onBackToLearn,
    this.title = '期末闯关',
    this.intro = '期末闯关地图：挑一关，慢慢来。',
    this.doneText = '本册学完啦！休息一下，看看远处吧。',
    this.stageLabels,
  });
  final String title;

  /// 地图页顶部的一句话说明（课内「闯一闯」用本课口径，不再写「期末」）。
  final String intro;

  /// 全部小关通过后的一句话（期末用「本册学完啦」，课内闯关换成本课口径）。
  final String doneText;

  /// 每一关的名字（与 [stages] 一一对应）；没有就只写「第 N 关」。
  final List<String>? stageLabels;
  final List<MapStage> stages;
  final Widget Function(
    BuildContext context,
    MapStage stage,
    void Function(bool passed) onDone,
  )
  stageBuilder;

  /// 全部小关第一次通过时只调用一次。
  final VoidCallback? onVolumeDone;
  final VoidCallback? onBackToLearn;

  @override
  State<FinalMapPage> createState() => _FinalMapPageState();
}

class _FinalMapPageState extends State<FinalMapPage> {
  final Set<String> _passed = {};
  final Set<String> _failed = {};
  bool _eventSent = false;

  void _open(MapStage stage) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => widget.stageBuilder(ctx, stage, (passed) {
          Navigator.of(ctx).pop();
          if (!passed) {
            setState(() => _failed.add(stage.id));
            return;
          }
          setState(() {
            _passed.add(stage.id);
            _failed.remove(stage.id);
          });
          if (!_eventSent && _passed.length == widget.stages.length) {
            _eventSent = true;
            widget.onVolumeDone?.call();
          }
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _passed.length == widget.stages.length;
    return Scaffold(
      appBar: AppBar(
        leading: const MathBackButton(),
        title: Text(widget.title),
        actions: [MathFeedback.forGame(gameId: 'final-map')],
      ),
      body: SafeArea(
        child: MathContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.intro),
              const SizedBox(height: 12),
              for (var i = 0; i < widget.stages.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LxCard(
                    key: Key('map-stage-${widget.stages[i].id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '第 ${i + 1} 关'
                            '${widget.stageLabels == null ? '' : '：${widget.stageLabels![i]}'}'
                            '${_passed.contains(widget.stages[i].id)
                                ? ' 已通过'
                                : _failed.contains(widget.stages[i].id)
                                ? ' 还没过，再试一次'
                                : ''}',
                          ),
                        ),
                        LxButton.secondary(
                          label: _passed.contains(widget.stages[i].id)
                              ? '再玩一次'
                              : '去闯关',
                          expand: false,
                          onPressed: () => _open(widget.stages[i]),
                        ),
                      ],
                    ),
                  ),
                ),
              if (all)
                LxCard(
                  key: const Key('map-volume-done'),
                  child: Text(widget.doneText),
                ),
              if (widget.onBackToLearn != null)
                LxButton.secondary(
                  label: '回到学习',
                  onPressed: widget.onBackToLearn,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
