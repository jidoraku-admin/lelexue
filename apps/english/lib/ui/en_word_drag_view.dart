import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show GameSubmitButton;

import 'en_tile.dart';

/// 词卡拖拼的拼块区（EN-T-406）：与共通 DragBuildView 同一套引擎，但
/// ① 点一个字母块自动进下一个空槽，点已放的块退回托盘，拖放照旧可用；
/// ② 槽与「检查」之间留足间距（5 字母第二行不再贴着按钮）。
/// 只用于 grid 布局（词卡拖拼）。判定、锁定、提示全部在 [DragBuildEngine]。
class EnWordDragView extends StatefulWidget {
  const EnWordDragView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.undoLabel = '撤回',
    this.clearLabel = '清空',
    this.onSubmitted,
  });

  final DragBuildEngine engine;
  final String submitLabel;
  final String undoLabel;
  final String clearLabel;
  final ValueChanged<BuildResult>? onSubmitted;

  @override
  State<EnWordDragView> createState() => _EnWordDragViewState();
}

class _EnWordDragViewState extends State<EnWordDragView> {
  BuildResult? _last;

  DragBuildEngine get _e => widget.engine;

  DragPart _part(String id) => _e.config.parts.firstWhere((p) => p.id == id);

  /// 点托盘里的块：放进第一个空槽（按槽顺序）；没有空槽不动。
  void _tapPart(String partId) {
    if (_e.completed) return;
    for (final s in _e.config.slots) {
      if (!_e.placements.containsKey(s.id) && !_e.isLocked(s.id)) {
        setState(() {
          _e.place(s.id, partId);
          _last = null;
        });
        return;
      }
    }
  }

  /// 点槽里已放的块：退回托盘（锁定的对块不动）。
  void _tapSlot(DragSlot slot) {
    if (!_e.placements.containsKey(slot.id)) return;
    setState(() {
      _e.remove(slot.id);
      _last = null;
    });
  }

  void _submit() {
    setState(() => _last = _e.submit());
    widget.onSubmitted?.call(_last!);
  }

  String _labelOf(String partId) => _part(partId).label ?? partId;

  @override
  Widget build(BuildContext context) {
    final done = _e.completed;
    final hints = <String>[
      if (_last != null && !done && _e.hintsAvailable)
        for (final id in _e.placements.values.toSet())
          if (_e.hintFor(id) != null) _e.hintFor(id)!,
    ];
    final placed = _e.placements.values.toSet();
    final trayIds = [
      for (final id in _e.tray)
        if (_part(id).reusable || !placed.contains(id)) id,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _board(),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [for (final id in trayIds) _trayPart(id, done)],
        ),
        if (done) const Text('搭建完成！', textAlign: TextAlign.center),
        for (final h in hints) Text('提示：$h'),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: done || !_e.canUndo
                  ? null
                  : () => setState(() {
                      _e.undo();
                      _last = null;
                    }),
              child: Text(widget.undoLabel),
            ),
            TextButton(
              onPressed: done
                  ? null
                  : () => setState(() {
                      _e.clear();
                      _last = null;
                    }),
              child: Text(widget.clearLabel),
            ),
            const SizedBox(width: 12),
            GameSubmitButton(
              onPressed: done ? null : _submit,
              label: widget.submitLabel,
            ),
          ],
        ),
      ],
    );
  }

  Widget _board() {
    final rows = <int, List<DragSlot>>{};
    for (final s in _e.config.slots) {
      rows.putIfAbsent(s.row!, () => []).add(s);
    }
    final keys = rows.keys.toList()..sort();
    return Column(
      children: [
        for (final r in keys)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final s in (rows[r]!..sort((a, b) => a.col!.compareTo(b.col!))))
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: _slot(s),
                ),
            ],
          ),
      ],
    );
  }

  Widget _slot(DragSlot slot) {
    final partId = _e.placements[slot.id];
    final ok = _last?.perSlot?[slot.id];
    final locked = _e.isLocked(slot.id);
    Color color = const Color(0xFFF3F3F3);
    if (ok == true && partId != null) color = const Color(0xFFDFF5E1);
    if (ok == false) color = const Color(0xFFFFE3E0);
    if (_e.completed && partId != null) color = const Color(0xFFDFF5E1);
    return DragTarget<String>(
      key: ValueKey('slot-${slot.id}'),
      onWillAcceptWithDetails: (d) =>
          slot.acceptsKind.contains(_part(d.data).kind) && !locked,
      onAcceptWithDetails: (d) => setState(() {
        _e.place(slot.id, d.data);
        _last = null;
      }),
      builder: (context, candidate, _) => GestureDetector(
        onTap: () => _tapSlot(slot),
        child: Container(
          width: 64,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              width: candidate.isNotEmpty ? 2 : 1,
              color: candidate.isNotEmpty
                  ? const Color(0xFF2962FF)
                  : const Color(0xFFBDBDBD),
            ),
          ),
          child: partId == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (locked) const Icon(Icons.lock, size: 14),
                    Flexible(
                      child: Text(
                        _labelOf(partId),
                        style: enTileStyle(fontSize: 20),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _trayPart(String id, bool done) {
    final chip = Material(
      color: const Color(0xFFF3F3F3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Text(_labelOf(id), style: enTileStyle(fontSize: 20)),
      ),
    );
    if (done) return KeyedSubtree(key: ValueKey('part-$id'), child: chip);
    return Draggable<String>(
      key: ValueKey('part-$id'),
      data: id,
      feedback: Opacity(opacity: 0.8, child: chip),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: GestureDetector(onTap: () => _tapPart(id), child: chip),
    );
  }
}
