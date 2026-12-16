// 第一章「实验室解谜」样板（PH-IN-18，依 PH-RV-106 定稿）：斜面小车。
// 玩的动作就是知识：调坡度与起点，看路程 s 与时间 t，让平均速度 v = s / t 命中目标区间。
// 无倒计时、无扣血、无排名；没命中只给温和提示与原因。原创内容。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 难度档（自选，不排名）。
enum PuzzleTier { basic, standard, advanced }

extension PuzzleTierInfo on PuzzleTier {
  String get label => switch (this) {
    PuzzleTier.basic => '基础',
    PuzzleTier.standard => '标准',
    PuzzleTier.advanced => '提高',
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

const String kPuzzleLesson = '你刚才用到的道理：平均速度 v = s ÷ t。路程相同，用时越短，平均速度越大。';

class Ch01LabPuzzlePage extends StatefulWidget {
  const Ch01LabPuzzlePage({super.key, this.onSolved});
  final VoidCallback? onSolved;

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

  void _run() {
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
      _tip =
          '${low ? '小车平均速度偏小' : '小车平均速度偏大'}：v = s ÷ t，'
          '${low ? '坡再陡一点或换个起点试试' : '坡缓一点或起点近一点试试'}。'
          '${lowered ? '已为你换成「标准」档，提示可以看。' : ''}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final (lo, hi) = _tier.target;
    final s = kStartDistance[_start];
    final t = puzzleTime(_slope, _start);
    final v = s / t;
    final range = '${lo.toStringAsFixed(1)}～${hi.toStringAsFixed(1)}';
    return Scaffold(
      appBar: AppBar(title: const Text('实验室解谜：斜面小车')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('让小车的平均速度落在 $range m/s。'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final p in PuzzleTier.values)
                ChoiceChip(
                  key: Key('puzzle-tier-${p.name}'),
                  label: Text(p.label),
                  selected: _tier == p,
                  onSelected: (_) => setState(() {
                    _tier = p;
                    _misses = 0;
                    _tip = null;
                  }),
                ),
            ],
          ),
          if (_tier == PuzzleTier.standard)
            TextButton(
              key: const Key('puzzle-hint-toggle'),
              onPressed: () => setState(() => _showHint = !_showHint),
              child: Text(_showHint ? '收起提示' : '看提示'),
            ),
          if (_tier == PuzzleTier.basic ||
              (_tier == PuzzleTier.standard && _showHint))
            Text('提示线：v 在 $range m/s 之间就对了。', key: const Key('puzzle-hint')),
          const SizedBox(height: 12),
          const Text('坡度（缓 → 陡）'),
          Slider(
            key: const Key('puzzle-slope'),
            value: _slope.toDouble(),
            min: 0,
            max: 2,
            divisions: 2,
            onChanged: (x) => setState(() => _slope = x.round()),
          ),
          const Text('起点离终点（近 → 远）'),
          Slider(
            key: const Key('puzzle-start'),
            value: _start.toDouble(),
            min: 0,
            max: 2,
            divisions: 2,
            onChanged: (x) => setState(() => _start = x.round()),
          ),
          Text(
            '路程 s = ${s.toStringAsFixed(1)} m，'
            '用时 t = ${t.toStringAsFixed(2)} s，'
            '平均速度 v = s ÷ t = ${v.toStringAsFixed(2)} m/s',
            key: const Key('puzzle-readout'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('puzzle-run'),
            onPressed: _solved ? null : _run,
            child: const Text('放小车'),
          ),
          if (_tip != null) Text(_tip!, key: const Key('puzzle-tip')),
          if (_solved) ...[
            const SizedBox(height: 12),
            const Text('命中目标！', key: Key('puzzle-solved')),
            const Text(kPuzzleLesson, key: Key('puzzle-lesson')),
          ],
        ],
      ),
    );
  }
}
