import 'package:material_ui/material_ui.dart';

import '../game_kit/engines.dart';
import '../game_kit/game_kit.dart';
import 'game_submit_button.dart';

/// 拖拽搭建玩法的渲染组件（S-20，game-kit.md §10）。
/// 只负责展示与交互，放置、判定、锁定、提示全部由 [DragBuildEngine] 完成；
/// 不读部件含义，不计分。支持拖放与「点选部件再点槽位」两种放置方式。
class DragBuildView extends StatefulWidget {
  const DragBuildView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.undoLabel = '撤回',
    this.clearLabel = '清空',
    this.wrongNotice = '还没全对，看看标红的地方再想想。',
    this.tapHint,
    this.fixedSlotHeight = false,
    this.onSubmitted,
  });

  /// 已 start 的引擎。
  final DragBuildEngine engine;
  final String submitLabel;
  final String undoLabel;
  final String clearLabel;

  /// 判错后的文字提示（只靠红底色，色觉障碍与读屏用户收不到）；具体提示仍是连错 3 次后才出。
  final String wrongNotice;

  /// 点选放置的说明：手机上部件托盘与槽位可能隔着一屏，拖动要边拖边滚；写明点选办法（默认不显示，学科按需传入）。
  final String? tapHint;

  /// 自由布局下槽位高度固定为 h：标签放不下就整体缩小，不撑高压住下面的槽位（默认 false：高度随文字增高）。
  final bool fixedSlotHeight;

  /// 每次提交后回调（引擎本身也会上报）。
  final ValueChanged<BuildResult>? onSubmitted;

  @override
  State<DragBuildView> createState() => _DragBuildViewState();
}

class _DragBuildViewState extends State<DragBuildView> {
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
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [for (final id in trayIds) _trayPart(id, done)],
        ),
        if (!done && widget.tapHint != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              widget.tapHint!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF757575)),
            ),
          ),
        if (done) const Text('搭建完成！', textAlign: TextAlign.center),
        if (_last != null && !done && hints.isEmpty)
          Semantics(
            liveRegion: true,
            child: Text(widget.wrongNotice, textAlign: TextAlign.center),
          ),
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
                  child: _slot(s, s.w ?? 80, s.h ?? 56,
                      fixed: widget.fixedSlotHeight),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// [fixed]：自由布局里槽位按坐标摆，高度不能随文字增高，否则压住下面的槽位；
  /// 文字放不下时整体缩小（FittedBox）而不是撑高。
  Widget _slot(DragSlot slot, double w, double h, {bool fixed = false}) {
    final partId = _e.placements[slot.id];
    final ok = _last?.perSlot?[slot.id];
    final locked = _e.isLocked(slot.id);
    Color color = const Color(0xFFF3F3F3);
    if (ok == true && partId != null) color = const Color(0xFFDFF5E1);
    if (ok == false) color = const Color(0xFFFFE3E0);
    // 槽全对（搭建完成）时一律取绿，不再残留红色。
    if (_e.completed && partId != null) color = const Color(0xFFDFF5E1);
    final Widget? content = partId == null
        ? (slot.label == null
            ? null
            : Text(
                slot.label!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF9E9E9E)),
              ))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (locked) const Icon(Icons.lock, size: 14),
              Flexible(
                child: Text(_labelOf(partId), textAlign: TextAlign.center),
              ),
            ],
          );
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
            // 网格布局：高度按内容增高（h 只是最小高度），长标签换行而不是被截断。
            // 自由布局（fixed）：高度固定为 h，内容放不下时整体缩小，不压住下面的槽位。
            height: fixed ? h : null,
            constraints: fixed ? null : BoxConstraints(minHeight: h),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
            child: fixed
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: w - 12),
                      child: content,
                    ),
                  )
                : content,
          ),
        ),
      ),
    );
  }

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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(_labelOf(id)),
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
