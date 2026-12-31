// 第 7 单元 R7 期末闯关地图（MA-61）。
// 按薄弱点从前六单元已有玩法里抽 3–5 个小关串成一张图，不新写题；地图本身不判，只记各小关结果。
// 无倒计时、无排名；小关没过只说「再来一次」，不扣分；一次走完只发一次结业事件。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback/math_feedback.dart';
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
    this.bannerText,
    this.scene,
    this.stageTitle,
    this.doneText = '本册学完啦！休息一下，看看远处吧。',
  });
  final String title;

  /// 横幅上的话；为空时按 [title] 写。
  final String? bannerText;

  /// 横幅与大卡配的场景图；为空时用第 7 单元图。
  final Widget? scene;

  /// 每关「玩什么」的短标题；为空时只写「第 N 关」。
  final String Function(MapStage stage)? stageTitle;

  /// 全部小关通过后的一句话（期末用「本册学完啦」，课内闯关换成本课口径）。
  final String doneText;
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

  String _stageName(int i) {
    final stage = widget.stages[i];
    final what = widget.stageTitle?.call(stage);
    final base = what == null ? '第 ${i + 1} 关' : '第 ${i + 1} 关 · $what';
    if (_passed.contains(stage.id)) return '$base（已通过）';
    return _failed.contains(stage.id) ? '$base（还没过，再试一次）' : base;
  }

  /// 只有一两关时用大卡：配场景图，标题写明玩什么，不空着半屏。
  Widget _bigStageCard(int i, Color color, bool wide) {
    final stage = widget.stages[i];
    final passed = _passed.contains(stage.id);
    return LxCard(
      key: Key('map-stage-${stage.id}'),
      outlineColor: passed ? LxColors.correct : null,
      outlineWidth: 2,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _stageName(i),
                    style: TextStyle(
                      fontSize: wide ? 22 : 18,
                      fontWeight: FontWeight.w800,
                      color: LxColors.text,
                    ),
                  ),
                ),
                LxButton.primary(
                  label: passed ? '再玩一次' : '去闯关',
                  expand: false,
                  onPressed: () => _open(stage),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _passed.length == widget.stages.length;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final color = LxColors.subjectColor('math');
    Widget? sceneCopy() =>
        widget.scene ??
        SceneAssets.unit('math', 7, alignment: const Alignment(0.7, 0));
    final scene = sceneCopy();
    final big = widget.stages.length <= 2;
    final banner = ClipRRect(
      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
      child: Container(
        key: const Key('map-banner'),
        height: wide ? 110 : 76,
        color: color.withValues(alpha: 0.10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!big) ?scene,
            if (!big) Container(color: Colors.white.withValues(alpha: 0.35)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.bannerText ?? '${widget.title}：挑一关，慢慢来。',
                  style: TextStyle(
                    fontSize: wide ? 22 : 18,
                    fontWeight: FontWeight.w800,
                    color: LxColors.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // 一两关：只留一张完整大图（不裁，视视头不被切），关卡卡片不再各配一张同样的图；
    // 宽屏两张卡左右并排，窄屏上下排。
    final bigImage = big && scene != null
        ? Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
              child: AspectRatio(aspectRatio: 960 / 400, child: scene),
            ),
          )
        : null;
    final bigCards = big && wide
        ? Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widget.stages.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: _bigStageCard(i, color, wide)),
                ],
              ],
            ),
          )
        : null;
    final stageList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?bigImage,
        ?bigCards,
        for (var i = 0; i < widget.stages.length; i++)
          if (bigCards == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: big
                  ? _bigStageCard(i, color, wide)
                  : LxCard(
                      key: Key('map-stage-${widget.stages[i].id}'),
                      outlineColor: _passed.contains(widget.stages[i].id)
                          ? LxColors.correct
                          : null,
                      outlineWidth: 2,
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _passed.contains(widget.stages[i].id)
                                  ? LxColors.correct
                                  : color,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _stageName(i),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: LxColors.text,
                              ),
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
      ],
    );
    final progress = PracticeMapProgress(
      done: _passed.length,
      total: widget.stages.length,
      onBackToLearn: widget.onBackToLearn,
    );
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: LxColors.background,
        surfaceTintColor: LxColors.background,
        actions: [MathFeedback.forGame(gameId: 'final-map')],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                banner,
                const SizedBox(height: 16),
                if (wide && big && bigImage != null)
                  // 一两关的宽屏：左图（限高）右关卡卡，首屏就能看到「第 N 关」和「去闯关」。
                  // 电脑版放大一档（文字 ×1.2），图与关卡卡在屏内垂直居中，下半屏不空着。
                  MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(
                        MediaQuery.of(context).textScaler.scale(1) * 1.2,
                      ),
                    ),
                    child: Row(
                      key: const Key('map-wide-big'),
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              LxTheme.cardRadius,
                            ),
                            child: AspectRatio(
                              aspectRatio: 960 / 400,
                              child: scene,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < widget.stages.length; i++)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _bigStageCard(i, color, wide),
                                ),
                              if (all)
                                LxCard(
                                  key: const Key('map-volume-done'),
                                  child: Text(widget.doneText),
                                ),
                              progress,
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: stageList),
                      const SizedBox(width: 20),
                      Expanded(flex: 4, child: progress),
                    ],
                  )
                else ...[
                  progress,
                  const SizedBox(height: 12),
                  stageList,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 地图右栏（窄屏在顶部）：已通过几关 + 回到学习。不计分、不排名。
class PracticeMapProgress extends StatelessWidget {
  const PracticeMapProgress({
    super.key,
    required this.done,
    required this.total,
    this.onBackToLearn,
  });
  final int done;
  final int total;
  final VoidCallback? onBackToLearn;

  @override
  Widget build(BuildContext context) => LxCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ProgressRing(
              done: done,
              total: total,
              size: 72,
              color: LxColors.subjectColor('math'),
              trackColor: LxColors.tileEdge,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '已通过 $done 关，共 $total 关',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: LxColors.text,
                ),
              ),
            ),
          ],
        ),
        if (onBackToLearn != null) ...[
          const SizedBox(height: 12),
          LxButton.secondary(label: '回到学习', onPressed: onBackToLearn),
        ],
      ],
    ),
  );
}
