// 第一章 P4「选择参照物」操作版（PH-IN-73）：拖小旗到物体上当参照物，看被研究物体动不动。
// 场景与文案在 assets/pep/g8a/data/ch01_p4_frame_drag.json，本文件不含中文文案。
import 'dart:convert';

import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'physics_settlement.dart';
import 'feedback_entry.dart';

import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;
import 'package:shared/widgets/widgets.dart';

import 'concept/concept_player.dart';
import 'story/story_data.dart';
import 'core/slice_progress.dart';
import 'mastery/mastery_settlement.dart';

/// 参照物图标：用 Material 图标绘制，不依赖系统 emoji 字体（Web 无字体时会显示空白）。
Widget frameIconWidget(String emoji, double size) {
  const map = <String, IconData>{
    '☁️': Icons.cloud_rounded,
    '⛰️': Icons.landscape_rounded,
    '⛵': Icons.sailing_rounded,
    '✈️': Icons.flight_rounded,
    '🛩️': Icons.flight_rounded,
    '🌳': Icons.park_rounded,
    '🏟️': Icons.stadium_rounded,
    '💡': Icons.lightbulb_rounded,
    '🗼': Icons.cell_tower_rounded,
    '🚃': Icons.directions_railway_rounded,
    '🚆': Icons.train_rounded,
    '🚙': Icons.directions_car_rounded,
    '🚗': Icons.directions_car_rounded,
    '🚚': Icons.local_shipping_rounded,
    '🧍': Icons.person_rounded,
    '🧑‍✈️': Icons.person_pin_rounded,
    '🪵': Icons.forest_rounded,
    '🛶': Icons.kayaking_rounded,
  };
  final data = map[emoji];
  if (data == null) return Text(emoji, style: TextStyle(fontSize: size));
  return Icon(data, size: size, color: const Color(0xFF37474F));
}

class FrameObject {
  const FrameObject(this.label, this.icon, this.v);
  final String label;
  final String icon;

  /// 相对地面的速度（正向右）。
  final double v;
}

class FrameScene {
  const FrameScene({
    required this.subject,
    required this.icon,
    required this.v,
    required this.wantStatic,
    required this.objects,
  });
  final String subject;
  final String icon;
  final double v;
  final bool wantStatic;
  final List<FrameObject> objects;

  /// 以第 i 个物体为参照物时，被研究物体是否静止。
  bool isStaticTo(int i) => (v - objects[i].v).abs() < 1e-9;

  /// 选第 i 个物体是否达成任务。
  bool judge(int i) => isStaticTo(i) == wantStatic;
}

class P4DragData {
  const P4DragData(this.texts, this.scenes);
  final Map<String, String> texts;
  final List<FrameScene> scenes;

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

const p4DragTextKeys = [
  'pageTitle',
  'conceptOpen',
  'progress',
  'hint',
  'goalStatic',
  'goalMoving',
  'relStatic',
  'relMoving',
  'feedbackCorrect',
  'feedbackWrong',
  'next',
  'summary',
  'passed',
  'failed',
  'back',
];

P4DragData parseP4DragData(String source) {
  final root = jsonDecode(source);
  if (root is! Map || root['texts'] is! Map || root['scenes'] is! List) {
    throw const FormatException('ch01_p4_frame_drag：缺少 texts 或 scenes');
  }
  final texts = {
    for (final e in (root['texts'] as Map).entries)
      if (e.value is String) e.key as String: e.value as String,
  };
  for (final k in p4DragTextKeys) {
    if ((texts[k] ?? '').isEmpty) {
      throw FormatException('ch01_p4_frame_drag：texts 缺少 $k');
    }
  }
  final scenes = <FrameScene>[
    for (final s in root['scenes'] as List)
      FrameScene(
        subject: s['subject'] as String,
        icon: s['subjectIcon'] as String,
        v: (s['subjectV'] as num).toDouble(),
        wantStatic: s['goal'] == 'static',
        objects: [
          for (final o in s['objects'] as List)
            FrameObject(
              o['label'] as String,
              o['icon'] as String,
              (o['v'] as num).toDouble(),
            ),
        ],
      ),
  ];
  for (final s in scenes) {
    if (!List.generate(s.objects.length, s.judge).contains(true)) {
      throw FormatException('ch01_p4_frame_drag：${s.subject} 没有可达成任务的参照物');
    }
  }
  return P4DragData(texts, scenes);
}

class P4FrameDragPage extends StatefulWidget {
  const P4FrameDragPage({super.key, this.source});

  /// 测试可直接注入 JSON；为空则读取资源文件。
  final String? source;

  @override
  State<P4FrameDragPage> createState() => _P4FrameDragPageState();
}

class _P4FrameDragPageState extends State<P4FrameDragPage> {
  final List<bool> _results = [];
  int _index = 0;
  int? _chosen;
  P4DragData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parseP4DragData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch01_p4_frame_drag.json'))
          .then((s) {
            if (mounted) setState(() => _data = parseP4DragData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _place(P4DragData d, int i) {
    if (_chosen != null) return;
    setState(() {
      _chosen = i;
      _results.add(d.scenes[_index].judge(i));
    });
  }

  Future<void> _openConcept() async {
    final segment = await loadConceptOrNull('K3');
    if (segment == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConceptPlayer(
          segment: segment,
          animationKey: k3AnimationKey,
          service: k3ServiceFor(),
          onFinished: (_) => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? Text('$_error', key: const Key('p4-error'))
              : const CircularProgressIndicator(),
        ),
      );
    }
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle', {
        'unit': PhysicsCatalog.current.unit(1).title,
      }),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'p4_frame_drag',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      trailing: LxIconButton(
        key: const Key('concept-k3-open'),
        onPressed: _openConcept,
        icon: Icons.play_circle_rounded,
        tooltip: d.text('conceptOpen'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _index >= d.scenes.length
            ? _buildSummary(d)
            : SingleChildScrollView(child: _buildScene(context, d)),
      ),
    );
  }

  Widget _buildScene(BuildContext context, P4DragData d) {
    final s = d.scenes[_index];
    final chosen = _chosen;
    final correct = chosen != null && s.judge(chosen);
    // 被研究物体相对所选参照物的位移：相对速度决定走向（放下后才播放）。
    final rel = chosen == null ? 0.0 : (s.v - s.objects[chosen].v);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          d.text('progress', {'n': _index + 1, 'total': d.scenes.length}),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(
          d.text(s.wantStatic ? 'goalStatic' : 'goalMoving', {
            'subject': s.subject,
          }),
          key: const Key('p4d-goal'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(d.text('hint'), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        // 舞台：被研究物体在参照物视角下的位置。
        Container(
          height: 90,
          decoration: BoxDecoration(
            color: LxColors.subjectTint('physics'),
            borderRadius: BorderRadius.circular(14),
          ),
          child: LayoutBuilder(
            builder: (_, c) {
              final span = (c.maxWidth - 56).clamp(0.0, double.infinity);
              final x = (0.1 + 0.15 * rel).clamp(0.0, 1.0) * span;
              return Stack(
                children: [
                  AnimatedPositioned(
                    key: const Key('p4d-subject'),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeInOut,
                    left: x,
                    top: 14,
                    child: Column(
                      children: [
                        frameIconWidget(s.icon, 36),
                        Text(s.subject, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < s.objects.length; i++)
              DragTarget<int>(
                onAcceptWithDetails: (_) => _place(d, i),
                builder: (_, cand, _) => InkWell(
                  key: Key('p4d-obj-$i'),
                  onTap: chosen == null ? () => _place(d, i) : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: chosen == i
                            ? (correct ? LxColors.correct : LxColors.error)
                            : LxColors.subjectColor('physics')
                                  .withValues(alpha: cand.isNotEmpty ? 1 : 0.3),
                        width: chosen == i || cand.isNotEmpty ? 3 : 1.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        frameIconWidget(s.objects[i].icon, 28),
                        Text(
                          s.objects[i].label,
                          style: const TextStyle(fontSize: 13),
                        ),
                        if (chosen == i)
                          const Icon(Icons.flag_rounded, size: 18, color: Colors.red),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (chosen == null)
          const Center(
            child: Draggable<int>(
              key: Key('p4d-flag'),
              data: 0,
              feedback: Material(
                color: Colors.transparent,
                child: Icon(Icons.flag_rounded, size: 40, color: Colors.red),
              ),
              childWhenDragging: Opacity(
                opacity: 0.3,
                child: Icon(Icons.flag_rounded, size: 40, color: Colors.red),
              ),
              child: Icon(Icons.flag_rounded, size: 40, color: Colors.red),
            ),
          )
        else ...[
          Text(
            d.text(s.isStaticTo(chosen) ? 'relStatic' : 'relMoving', {
              'ref': s.objects[chosen].label,
              'subject': s.subject,
            }),
            key: const Key('p4d-rel'),
          ),
          const SizedBox(height: 6),
          Text(
            d.text(correct ? 'feedbackCorrect' : 'feedbackWrong'),
            style: TextStyle(
              color: correct ? LxColors.correct : LxColors.error,
            ),
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('p4d-next'),
            onPressed: () => setState(() {
              _index++;
              _chosen = null;
            }),
            label: d.text('next'),
          ),
        ],
      ],
    );
  }

  Widget _buildSummary(P4DragData d) {
    final correct = _results.where((r) => r).length;
    final passed = passesSliceLevel(correct: correct, total: _results.length);
    return PhysicsSettlement(
      results: _results,
      summaryLine:
          '${d.text('summary', {'correct': correct, 'total': _results.length})} '
          '${d.text(passed ? 'passed' : 'failed')}',
      learned: [
        SettlementLearnedItem(
          title: '这一局练了什么',
          explanation: settlementText(
            kind: MasteryKind.recognition,
            results: _results,
          ),
        ),
      ],
      nextLabel: d.text('back'),
      onNext: () => Navigator.of(context).maybePop(passed),
    );
  }
}
