import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show GameSubmitButton;

import 'en_one_row.dart';
import 'en_tile.dart';

/// 句子词块用的拖拼视图（重玩复验：一句话的词块放在同一行）：
/// 共通 DragBuildView 的英语版，行为（放置、判定、锁定、提示、按键）完全一样，
/// 只改托盘：一句话的词块放得下就排成一行，放不下先整体等比缩小（不小于 [minScale]），
/// 实在太长才换行。共通版托盘是自动换行，360 宽下「Point to your ear.」被拆成三个加一个。
class EnSentenceBuildView extends StatefulWidget {
  const EnSentenceBuildView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.undoLabel = '撤回',
    this.clearLabel = '清空',
    this.onSubmitted,
    this.minScale = 0.7,
  });

  /// 托盘整体最多缩到多小仍排一行；再小就换行。
  final double minScale;

  /// 已 start 的引擎。
  final DragBuildEngine engine;
  final String submitLabel;
  final String undoLabel;
  final String clearLabel;

  /// 每次提交后回调（引擎本身也会上报）。
  final ValueChanged<BuildResult>? onSubmitted;

  @override
  State<EnSentenceBuildView> createState() => _EnSentenceBuildViewState();
}

class _EnSentenceBuildViewState extends State<EnSentenceBuildView> {
  BuildResult? _last;

  DragBuildEngine get _e => widget.engine;

  DragPart _part(String id) => _e.config.parts.firstWhere((p) => p.id == id);

  void _place(String slotId, String partId) {
    setState(() {
      _e.place(slotId, partId);
      _last = null;
    });
  }

  void _tapSlot(DragSlot slot) {
    setState(() {
      if (_e.selectedPart != null) {
        _e.tapSlot(slot.id);
        _last = null;
      } else if (_e.placements.containsKey(slot.id)) {
        _e.remove(slot.id);
        _last = null;
      }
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
        const SizedBox(height: 8),
        _tray(trayIds, done),
        if (done) const Text('搭建完成！', textAlign: TextAlign.center),
        for (final h in hints) Text('提示：$h'),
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
    final c = _e.config;
    if (c.layout == BuildLayout.grid) {
      final rows = <int, List<DragSlot>>{};
      for (final s in c.slots) {
        rows.putIfAbsent(s.row!, () => []).add(s);
      }
      final keys = rows.keys.toList()..sort();
      return Column(
        children: [
          for (final r in keys)
            // 窄屏时放不下就换行，槽位保持 64×56，触控区不再缩小（S-76-l）。
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final s
                    in (rows[r]!..sort((a, b) => a.col!.compareTo(b.col!))))
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: _slot(s, 64, 56),
                  ),
              ],
            ),
        ],
      );
    }
    var width = 0.0, height = 0.0;
    for (final s in c.slots) {
      final right = s.x! + (s.w ?? 80);
      final bottom = s.y! + (s.h ?? 56);
      if (right > width) width = right;
      if (bottom > height) height = bottom;
    }
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              for (final s in c.slots)
                Positioned(
                  left: s.x,
                  top: s.y,
                  child: _slot(s, s.w ?? 80, s.h ?? 56),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slot(DragSlot slot, double w, double h) {
    final partId = _e.placements[slot.id];
    final ok = _last?.perSlot?[slot.id];
    final locked = _e.isLocked(slot.id);
    Color color = const Color(0xFFF3F3F3);
    if (ok == true && partId != null) color = const Color(0xFFDFF5E1);
    if (ok == false) color = const Color(0xFFFFE3E0);
    // 槽全对（搭建完成）时一律取绿，不再残留红色。
    if (_e.completed && partId != null) color = const Color(0xFFDFF5E1);
    return DragTarget<String>(
      key: ValueKey('slot-${slot.id}'),
      onWillAcceptWithDetails: (d) =>
          slot.acceptsKind.contains(_part(d.data).kind) && !locked,
      onAcceptWithDetails: (d) => _place(slot.id, d.data),
      builder: (context, candidate, _) => Semantics(
        container: true,
        button: true,
        onTap: () => _tapSlot(slot),
        label: partId == null
            ? '空位${slot.label == null ? '' : '：${slot.label}'}'
            : '已放：${_labelOf(partId)}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => _tapSlot(slot),
          child: Container(
            width: w,
            height: h,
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
                ? (slot.label == null
                      ? null
                      : Text(
                          slot.label!,
                          style: enTileStyle(color: const Color(0xFF9E9E9E)),
                        ))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (locked) const Icon(Icons.lock, size: 14),
                      Flexible(
                        // 槽宽固定：长词（birthday!）整体缩小，不在词中间断行
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _labelOf(partId),
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  static const double _chipPad = 12;

  TextStyle get _chipStyle => DefaultTextStyle.of(context).style;

  /// 托盘：一句话的词块同一行（放不下先整体缩小，缩到 [EnSentenceBuildView.minScale] 还放不下才换行）。
  Widget _tray(List<String> ids, bool done) => EnOneRow(
    labels: [for (final id in ids) _labelOf(id)],
    style: _chipStyle,
    chipPadding: 2 * _chipPad,
    minScale: widget.minScale,
    children: [for (final id in ids) _trayPart(id, done)],
  );

  Widget _trayPart(String id, bool done) {
    final selected = _e.selectedPart == id;
    final chip = Material(
      color: const Color(0xFFF3F3F3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: selected
            ? const BorderSide(width: 2, color: Color(0xFF2962FF))
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _chipPad, vertical: 10),
        child: Text(_labelOf(id), style: _chipStyle, maxLines: 1),
      ),
    );
    if (done) return KeyedSubtree(key: ValueKey('part-$id'), child: chip);
    return Draggable<String>(
      key: ValueKey('part-$id'),
      data: id,
      feedback: Opacity(opacity: 0.8, child: chip),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        label: _labelOf(id),
        onTap: () => setState(() => _e.selectPart(id)),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => setState(() => _e.selectPart(id)),
          child: chip,
        ),
      ),
    );
  }
}
