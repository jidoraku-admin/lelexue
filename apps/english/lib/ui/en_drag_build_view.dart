import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

import 'en_tile.dart';

/// 词卡拖拼用的拖拼视图（EN-T-406）：共通 DragBuildView 的英语版。
/// 与共通版的区别：①点托盘里的块直接放进下一个空槽，点已放的块退回，拖也可；
/// ②槽区与托盘、托盘与按钮之间留足间距，5 个字母换行后第二行槽不贴近检查钮；
/// ③块上的字走 [enTileStyle]，不依赖宿主主题。放置、判定、锁定、提示仍全由 [DragBuildEngine] 完成。
class EnBuildView extends StatefulWidget {
  const EnBuildView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.undoLabel = '撤回',
    this.clearLabel = '清空',
    this.onSubmitted,
    this.onChanged,
    this.partPicture,
    this.slotPicture,
    this.tapSelects = false,
  });

  /// 块上的配图（EN-T-479 听音摆放：每个物品有图，不只有字）。
  final Widget Function(String partId)? partPicture;

  /// 槽里没放块时的背景图（场景位置的示意图，淡色）。
  final Widget Function(DragSlot slot)? slotPicture;

  /// true：点托盘里的块只是「选中」，再点槽才放（位置有意义的玩法）；false：点块直接放进下一个空槽。
  final bool tapSelects;

  final DragBuildEngine engine;
  final String submitLabel;
  final String undoLabel;
  final String clearLabel;
  final ValueChanged<BuildResult>? onSubmitted;

  /// 摆放有变化（选牌、放进格子、撤回、清空）时回调，页面据此清掉旧提示。
  final VoidCallback? onChanged;

  @override
  State<EnBuildView> createState() => _EnBuildViewState();
}

class _EnBuildViewState extends State<EnBuildView> {
  BuildResult? _last;

  DragBuildEngine get _e => widget.engine;

  DragPart _part(String id) => _e.config.parts.firstWhere((p) => p.id == id);
  String _labelOf(String id) => _part(id).label ?? id;

  void _place(String slotId, String partId) => setState(() {
    _e.place(slotId, partId);
    _last = null;
    widget.onChanged?.call();
  });

  /// 点托盘里的块：放进第一个没有块、没锁的槽（按行列顺序）。
  void _tapPart(String partId) {
    if (_e.completed) return;
    if (widget.tapSelects) {
      setState(() {
        _e.selectPart(partId);
        _last = null;
        widget.onChanged?.call();
      });
      return;
    }
    final slots = [..._e.config.slots]
      ..sort((a, b) {
        final r = (a.row ?? 0).compareTo(b.row ?? 0);
        return r != 0 ? r : (a.col ?? 0).compareTo(b.col ?? 0);
      });
    for (final s in slots) {
      if (!_e.placements.containsKey(s.id) && !_e.isLocked(s.id)) {
        _place(s.id, partId);
        return;
      }
    }
  }

  /// 点槽：有块就退回托盘；没块而选中了块则放进来。
  void _tapSlot(DragSlot slot) => setState(() {
    if (_e.placements.containsKey(slot.id)) {
      _e.remove(slot.id);
    } else if (_e.selectedPart != null) {
      _e.tapSlot(slot.id);
    }
    _last = null;
    widget.onChanged?.call();
  });

  void _submit() {
    setState(() => _last = _e.submit());
    widget.onSubmitted?.call(_last!);
  }

  @override
  Widget build(BuildContext context) {
    final done = _e.completed;
    final hints = <String>[
      if (_last != null && !done && _e.hintsAvailable)
        for (final id in _e.placements.values.toSet())
          if (_e.hintFor(id) != null) _e.hintFor(id)!,
    ];
    final short = MediaQuery.sizeOf(context).height < 700;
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
        SizedBox(height: short ? 8 : 16),
        // 托盘区最少留两行高，拖走块时托盘变矮也不让槽区和按钮跳（EN-T-410）。
        // 矮屏（<700 高，如手机 360×640）少留一些，检查钮才不被挤出首屏。
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: short ? 76 : 112),
          child: Align(
            alignment: Alignment.topCenter,
            child: Wrap(
              key: const ValueKey('en-drag-tray'),
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [for (final id in trayIds) _trayPart(id, done)],
            ),
          ),
        ),
        if (done)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '搭建完成！',
              textAlign: TextAlign.center,
              style: enTileStyle(fontSize: 16),
            ),
          ),
        for (final h in hints) Text('提示：$h', style: enTileStyle(fontSize: 14)),
        // 与槽区、托盘留出固定间距，5 个字母换行后检查钮也不贴近第二行槽。
        SizedBox(height: short ? 10 : 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: done || !_e.canUndo
                  ? null
                  : () => setState(() {
                      _e.undo();
                      _last = null;
                      widget.onChanged?.call();
                    }),
              child: Text(widget.undoLabel),
            ),
            TextButton(
              onPressed: done
                  ? null
                  : () => setState(() {
                      _e.clear();
                      _last = null;
                      widget.onChanged?.call();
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
      rows.putIfAbsent(s.row ?? 0, () => []).add(s);
    }
    final keys = rows.keys.toList()..sort();
    return Column(
      children: [
        for (final r in keys)
          // 一行槽放不下时整行等比缩小（手机 360 宽 5 个槽，最右一格不能被裁）。
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final s
                    in (rows[r]!
                      ..sort((a, b) => (a.col ?? 0).compareTo(b.col ?? 0))))
                  Padding(padding: const EdgeInsets.all(3), child: _slot(s)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _slot(DragSlot slot) {
    final partId = _e.placements[slot.id];
    final ok = _last?.perSlot?[slot.id];
    final locked = _e.isLocked(slot.id);
    var color = const Color(0xFFF3F3F3);
    if (ok == true && partId != null) color = const Color(0xFFDFF5E1);
    if (ok == false) color = const Color(0xFFFFE3E0);
    if (_e.completed && partId != null) color = const Color(0xFFDFF5E1);
    return DragTarget<String>(
      key: ValueKey('slot-${slot.id}'),
      onWillAcceptWithDetails: (d) =>
          slot.acceptsKind.contains(_part(d.data).kind) && !locked,
      onAcceptWithDetails: (d) => _place(slot.id, d.data),
      builder: (context, candidate, _) => GestureDetector(
        onTap: () => _tapSlot(slot),
        child: Container(
          width: widget.slotPicture == null ? 64 : 62,
          height: widget.slotPicture == null ? 56 : 92,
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
          child: widget.slotPicture != null
              ? _pictureSlot(slot, partId, locked)
              : partId == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (locked) const Icon(Icons.lock, size: 14),
                    Flexible(
                      child: Text(
                        _labelOf(partId),
                        style: enTileStyle(fontSize: 22),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// 带图的槽：空槽显示淡色的位置示意图加中文名；放了块就显示那个块的图和词。
  Widget _pictureSlot(DragSlot slot, String? partId, bool locked) {
    if (partId == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(opacity: 0.35, child: widget.slotPicture!(slot)),
          if ((slot.label ?? '').isNotEmpty)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                slot.label!,
                maxLines: 1,
                style: enTileStyle(
                  fontSize: 13,
                  color: const Color(0xFF757575),
                ),
              ),
            ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (locked) const Icon(Icons.lock, size: 12),
        if (widget.partPicture != null) widget.partPicture!(partId),
        // EN-T-505：长词（grandmother）在窄槽里缩小成一行，不折行。
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _labelOf(partId),
            maxLines: 1,
            style: enTileStyle(fontSize: 15),
          ),
        ),
      ],
    );
  }

  Widget _trayPart(String id, bool done) {
    final selected = _e.selectedPart == id;
    final chip = Material(
      color: selected ? const Color(0xFFE3ECFF) : const Color(0xFFF3F3F3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: selected
            ? const BorderSide(color: Color(0xFF2962FF), width: 2)
            : BorderSide.none,
      ),
      // 不用 Container(alignment)：它在 Wrap 里会撑满整行宽，块竖着叠成一列、5 字母时被挤出可视区。
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: widget.partPicture == null
                ? Text(_labelOf(id), style: enTileStyle(fontSize: 22))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      widget.partPicture!(id),
                      Text(_labelOf(id), style: enTileStyle(fontSize: 16)),
                    ],
                  ),
          ),
        ),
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
