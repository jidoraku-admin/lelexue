// 第一章「实验室解谜」样板（PH-IN-18，依 PH-RV-106 定稿）：斜面小车。
// 玩的动作就是知识：调坡度与起点，看路程 s 与时间 t，让平均速度 v = s / t 命中目标区间。
// 无倒计时、无扣血、无排名；没命中只给温和提示与原因。原创内容。
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';
import 'physics_settlement.dart';

import 'core/physics_assets.dart';

/// 难度档（自选，不排名）。
enum PuzzleTier { basic, standard, advanced }

extension PuzzleTierInfo on PuzzleTier {
  /// 文案键（档名文字在 ch01_lab_puzzle.json 的 texts 中）。
  String get textKey => switch (this) {
    PuzzleTier.basic => 'tierBasic',
    PuzzleTier.standard => 'tierStandard',
    PuzzleTier.advanced => 'tierAdvanced',
  };

  /// 目标平均速度区间（m/s）：提高档更窄。
  (double, double) get target => switch (this) {
    PuzzleTier.basic => (0.8, 1.4),
    PuzzleTier.standard => (0.8, 1.2),
    PuzzleTier.advanced => (0.9, 1.1),
  };
}

/// 坡度档的加速度（m/s²），三档由缓到陡。
const List<double> kSlopeAccel = [0.4, 0.8, 1.6];

/// 起点离终点的路程档（m）。
const List<double> kStartDistance = [1.0, 2.0, 3.0];

/// 小车从静止滑下，通过 s 米用时 t = sqrt(2s / a)。
double puzzleTime(int slope, int start) =>
    math.sqrt(2 * kStartDistance[start] / kSlopeAccel[slope]);

/// 平均速度 v = s / t。
double puzzleSpeed(int slope, int start) =>
    kStartDistance[start] / puzzleTime(slope, start);

bool puzzleHit(PuzzleTier tier, int slope, int start) {
  final (lo, hi) = tier.target;
  final v = puzzleSpeed(slope, start);
  return v >= lo && v <= hi;
}

/// 连续两次没命中，提高档自动降为标准（不出失败画面）。
PuzzleTier tierAfterMisses(PuzzleTier tier, int consecutiveMisses) =>
    tier == PuzzleTier.advanced && consecutiveMisses >= 2
    ? PuzzleTier.standard
    : tier;

/// 解谜页文案键（PH-IN-24：文案移出 Dart，数据在 ch01_lab_puzzle.json）。
const puzzleTextKeys = [
  'pageTitle',
  'tierBasic',
  'tierStandard',
  'tierAdvanced',
  'goal',
  'hintShow',
  'hintHide',
  'hintLine',
  'slopeLabel',
  'startLabel',
  'readout',
  'run',
  'tipLow',
  'tipHigh',
  'tipLowered',
  'solved',
  'lesson',
];

class PuzzleData {
  const PuzzleData(this.texts);
  final Map<String, String> texts;

  /// 取文案并代入占位符（花括号包名字）。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

PuzzleData parsePuzzleData(String source) {
  final root = jsonDecode(source);
  final raw = root is Map ? root['texts'] : null;
  if (raw is! Map) throw const FormatException('ch01_lab_puzzle：缺少 texts');
  final texts = {
    for (final e in raw.entries)
      if (e.value is String) e.key as String: e.value as String,
  };
  for (final k in puzzleTextKeys) {
    if ((texts[k] ?? '').isEmpty) {
      throw FormatException('ch01_lab_puzzle：texts 缺少 $k');
    }
  }
  return PuzzleData(texts);
}

class Ch01LabPuzzlePage extends StatefulWidget {
  const Ch01LabPuzzlePage({super.key, this.onSolved, this.source});
  final VoidCallback? onSolved;

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  @override
  State<Ch01LabPuzzlePage> createState() => _Ch01LabPuzzlePageState();
}

class _Ch01LabPuzzlePageState extends State<Ch01LabPuzzlePage> {
  PuzzleTier _tier = PuzzleTier.basic;
  int _slope = 0;
  int _start = 0;
  int _misses = 0;
  bool _solved = false;
  bool _showHint = false;
  String? _tip;
  PuzzleData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _data = parsePuzzleData(widget.source!);
    } else {
      loadPhysicsString(physicsData('ch01_lab_puzzle.json'))
          .then((s) {
            if (mounted) setState(() => _data = parsePuzzleData(s));
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _run() {
    final d = _data!;
    if (puzzleHit(_tier, _slope, _start)) {
      setState(() {
        _solved = true;
        _tip = null;
      });
      widget.onSolved?.call();
      return;
    }
    final v = puzzleSpeed(_slope, _start);
    final (lo, _) = _tier.target;
    final low = v < lo;
    final misses = _misses + 1;
    setState(() {
      _misses = misses;
      final next = tierAfterMisses(_tier, misses);
      final lowered = next != _tier;
      _tier = next;
      if (lowered) {
        _slope = 0;
        _start = 0;
      }
      _tip =
          d.text(low ? 'tipLow' : 'tipHigh') +
          (lowered ? d.text('tipLowered') : '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return LessonScaffold(
        subject: 'physics',
        title: '',
        phase: 2,
        onClose: () => Navigator.of(context).maybePop(),
        body: Center(
          child: _error != null
              ? Text('$_error', key: const Key('puzzle-error'))
              : const CircularProgressIndicator(),
        ),
      );
    }
    final (lo, hi) = _tier.target;
    final s = kStartDistance[_start];
    final t = puzzleTime(_slope, _start);
    final v = s / t;
    final range = '${lo.toStringAsFixed(1)}～${hi.toStringAsFixed(1)}';
    return LessonScaffold(
      subject: 'physics',
      title: d.text('pageTitle'),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      report: physicsReportButton(
        targetId: 'ch01_lab_puzzle',
        kind: FeedbackTargetKind.game,
        unit: 'u1',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(d.text('goal', {'range': range})),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final p in PuzzleTier.values)
                ChoiceChip(
                  key: Key('puzzle-tier-${p.name}'),
                  label: Text(d.text(p.textKey)),
                  selected: _tier == p,
                  onSelected: (_) => setState(() {
                    _tier = p;
                    _solved = false;
                    _misses = 0;
                    _tip = null;
                    _slope = 0;
                    _start = 0;
                  }),
                ),
            ],
          ),
          if (_tier == PuzzleTier.standard)
            LxButton.secondary(
              key: const Key('puzzle-hint-toggle'),
              onPressed: () => setState(() => _showHint = !_showHint),
              label: d.text(_showHint ? 'hintHide' : 'hintShow'),
            ),
          if (_tier == PuzzleTier.basic ||
              (_tier == PuzzleTier.standard && _showHint))
            Text(
              d.text('hintLine', {'range': range}),
              key: const Key('puzzle-hint'),
            ),
          const SizedBox(height: 12),
          Text(d.text('slopeLabel')),
          Slider(
            key: const Key('puzzle-slope'),
            value: _slope.toDouble(),
            min: 0,
            max: 2,
            divisions: 2,
            onChanged: (x) => setState(() {
              _slope = x.round();
              _solved = false;
            }),
          ),
          Text(d.text('startLabel')),
          Slider(
            key: const Key('puzzle-start'),
            value: _start.toDouble(),
            min: 0,
            max: 2,
            divisions: 2,
            onChanged: (x) => setState(() {
              _start = x.round();
              _solved = false;
            }),
          ),
          Text(
            d.text('readout', {
              's': s.toStringAsFixed(1),
              't': t.toStringAsFixed(2),
              'v': v.toStringAsFixed(2),
            }),
            key: const Key('puzzle-readout'),
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('puzzle-run'),
            onPressed: _solved ? null : _run,
            label: d.text('run'),
          ),
          if (_tip != null) Text(_tip!, key: const Key('puzzle-tip')),
          if (_solved) ...[
            const SizedBox(height: 12),
            PhysicsSettlement(
              key: const Key('puzzle-solved'),
              // 命中目标即通过：结算星级、文案与列表记录一致（PH-IN-159），试错次数只影响提示档位。
              results: const [true],
              summaryLine: d.text('solved'),
              learned: [
                SettlementLearnedItem(
                  title: d.text('pageTitle'),
                  explanation: d.text('lesson'),
                ),
              ],
              onNext: () => Navigator.of(context).maybePop(),
              onBackToLesson: () => Navigator.of(context).maybePop(),
            ),
          ],
        ],
      ),
    );
  }
}
