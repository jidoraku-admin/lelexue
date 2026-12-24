// MA-105「凑数框选」练习页：数字方阵里滑动（或先点一角再点对角）框出相邻的数，
// 加起来等于目标数就消掉；消够组数过关。无倒计时、无体力、无排行；框错不扣分，只给方向提示。
// 过关页列出这一局学到的内容，点开看解释。
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'sum_pick_judge.dart';

class SumPickPracticeLoader extends StatelessWidget {
  const SumPickPracticeLoader({
    super.key,
    required this.loadSource,
    this.onMasteryDrafts,
  });
  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: loadSource(),
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            const Center(
              key: Key('sum-pick-load-error'),
              child: Text('这组题暂时打不开，先去做别的题吧。'),
            ),
          );
        }
        if (!snap.hasData) {
          return mathLoadFrame(
            context,
            const Center(
              child: LxSkeleton(delay: Duration.zero, height: 120, width: 240),
            ),
          );
        }
        return SumPickPracticePage(
          items: parseSumPickItems(snap.data!),
          groupSize: parseSumPickGroupSize(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
        );
      },
    );
  }
}

class SumPickPracticePage extends StatefulWidget {
  const SumPickPracticePage({
    super.key,
    required this.items,
    this.groupSize = sumPickDefaultGroupSize,
    this.tracker,
    this.onMasteryDrafts,
    this.playSound = true,
  });
  final List<SumPickItem> items;
  final int groupSize;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  /// 消掉时的提示音（系统点击音）；测试里关掉。
  final bool playSound;

  @override
  State<SumPickPracticePage> createState() => _SumPickPageState();
}

class _SumPickPageState extends State<SumPickPracticePage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _recorded = false;
  int _groups = 0;
  bool _missed = false; // 本题框错过：不影响过关，只影响记录
  String? _feedback;
  final Set<(int, int)> _cleared = {};
  (int, int)? _anchor; // 点选模式的第一个角
  (int, int)? _dragFrom;
  SumPickRect? _preview;
  final List<SumPickItem> _done = [];

  int get _count => widget.items.length < widget.groupSize
      ? widget.items.length
      : widget.groupSize;
  SumPickItem get _item => widget.items[_index];
  bool get _passed => _groups >= _item.needGroups;

  void _apply(SumPickRect rect) {
    final item = _item;
    final ok = judgeSumPick(item, _cleared, rect);
    final msg = sumPickFeedback(item, _cleared, rect);
    setState(() {
      _anchor = null;
      _dragFrom = null;
      _preview = null;
      _feedback = msg;
      if (ok) {
        _groups++;
        for (var r = rect.r0; r <= rect.r1; r++) {
          for (var c = rect.c0; c <= rect.c1; c++) {
            _cleared.add((r, c));
          }
        }
      } else if (_checkable(rect)) {
        _missed = true;
      }
    });
    if (ok && widget.playSound) SystemSound.play(SystemSoundType.click);
    if (ok && _passed && !_recorded) {
      _recorded = true;
      _tracker.record(item.knowledgePointId, !_missed);
      final drafts = _tracker.takeNewDrafts();
      if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
    }
  }

  // 只框了一个数不算框错，不记失误。
  bool _checkable(SumPickRect r) =>
      sumPickInRect(_item, _cleared, r).count >= 2;

  void _restart() {
    setState(() {
      _cleared.clear();
      _groups = 0;
      _feedback = null;
      _anchor = null;
      _dragFrom = null;
      _preview = null;
    });
  }

  void _next() {
    _done.add(_item);
    setState(() {
      _index++;
      _recorded = false;
      _missed = false;
      _groups = 0;
      _feedback = null;
      _anchor = null;
      _dragFrom = null;
      _preview = null;
      _cleared.clear();
    });
  }

  (int, int)? _cellAt(Offset p, double cell) {
    final c = (p.dx / cell).floor();
    final r = (p.dy / cell).floor();
    if (r < 0 || c < 0 || r >= _item.rowCount || c >= _item.colCount) {
      return null;
    }
    return (r, c);
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _count) return _summary();
    final item = _item;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            '第 ${_index + 1} / $_count 关',
            key: const Key('sum-pick-progress'),
          ),
          const SizedBox(height: 8),
          Text(
            item.prompt,
            key: const Key('sum-pick-prompt'),
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            '目标：${item.target}　已消 $_groups / ${item.needGroups} 组',
            key: const Key('sum-pick-target'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _grid(item),
          if (_index == 0 && _groups == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(
                key: Key('sum-pick-tutorial'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app, size: 32),
                  SizedBox(width: 8),
                  Text('用手指在数字上滑一下，框住相邻的数'),
                ],
              ),
            ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(_feedback!, key: const Key('sum-pick-feedback')),
            if (!_passed && _missed && item.hint != null)
              Text('视视提示：${item.hint}', key: const Key('sum-pick-hint')),
          ],
          const SizedBox(height: 12),
          if (_passed)
            LxButton.primary(
              key: const Key('sum-pick-next'),
              onPressed: _next,
              label: _index + 1 < _count ? '下一关' : '完成',
            )
          else
            LxButton.secondary(
              key: const Key('sum-pick-restart'),
              label: '重新摆',
              onPressed: _restart,
            ),
        ],
      ),
    );
  }

  Widget _grid(SumPickItem item) {
    return LayoutBuilder(
      builder: (context, box) {
        final maxW = box.maxWidth.isFinite ? box.maxWidth : 320.0;
        final cell = (maxW / item.colCount).clamp(40.0, 72.0);
        final w = cell * item.colCount;
        final h = cell * item.rowCount;
        return GestureDetector(
          key: const Key('sum-pick-grid'),
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) {
            final p = _cellAt(d.localPosition, cell);
            if (p != null) setState(() => _dragFrom = p);
          },
          onPanUpdate: (d) {
            final from = _dragFrom;
            final p = _cellAt(d.localPosition, cell);
            if (from != null && p != null) {
              setState(() => _preview = SumPickRect.between(from, p));
            }
          },
          onPanEnd: (_) {
            final r = _preview;
            if (r != null && !_passed) {
              _apply(r);
            } else {
              setState(() {
                _dragFrom = null;
                _preview = null;
              });
            }
          },
          onTapUp: (d) {
            if (_passed) return;
            final p = _cellAt(d.localPosition, cell);
            if (p == null) return;
            final a = _anchor;
            if (a == null) {
              setState(() {
                _anchor = p;
                _preview = SumPickRect.between(p, p);
              });
            } else {
              _apply(SumPickRect.between(a, p));
            }
          },
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              children: [
                for (var r = 0; r < item.rowCount; r++)
                  for (var c = 0; c < item.colCount; c++)
                    Positioned(
                      left: c * cell,
                      top: r * cell,
                      width: cell,
                      height: cell,
                      child: _cell(item, r, c),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cell(SumPickItem item, int r, int c) {
    final gone = _cleared.contains((r, c));
    final picked = _preview?.contains(r, c) ?? false;
    final hintRing = _index == 0 && _groups == 0 && r == 0 && c <= 1;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: DecoratedBox(
        key: Key('sum-pick-cell-$r-$c'),
        decoration: BoxDecoration(
          color: gone
              ? Colors.transparent
              : picked
              ? const Color(0xFFFFE08A)
              : const Color(0xFFE8F1FF),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: gone ? Colors.transparent : const Color(0xFF7BA7E8),
          ),
          boxShadow: hintRing && !gone
              ? const [BoxShadow(color: Color(0xAAFFC400), blurRadius: 10)]
              : null,
        ),
        child: Center(
          child: gone
              ? const SizedBox.shrink()
              : Text(
                  '${item.rows[r][c]}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _summary() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: LxCard(
        key: const Key('sum-pick-rest'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '这一组做完啦！过了 ${_done.length} 关',
              key: const Key('sum-pick-summary'),
            ),
            const SizedBox(height: 8),
            const Text('这一局学到的内容（点开看解释）：'),
            for (var i = 0; i < _done.length; i++)
              Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  key: Key('sum-pick-learned-$i'),
                  title: Text(_done[i].learnedTitle),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_done[i].learnedExplain),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            const Text('视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。'),
          ],
        ),
      ),
    );
  }
}
