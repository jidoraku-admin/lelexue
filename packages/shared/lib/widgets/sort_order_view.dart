import 'package:material_ui/material_ui.dart';

import '../game_kit/engines.dart';
import '../game_kit/game_kit.dart';

/// 排序玩法的渲染组件（S-21，game-kit.md §9）。
/// 只负责展示与交互，判定、锁定、提示全部由 [SortEngine] 完成；
/// 不读条目含义，不计分。支持拖动换位与点选两项互换。
class SortOrderView extends StatefulWidget {
  const SortOrderView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.resetLabel = '重来',
    this.onSubmitted,
  });

  /// 已 start 的引擎。
  final SortEngine engine;
  final String submitLabel;
  final String resetLabel;

  /// 每次提交后回调（引擎本身也会上报）。
  final ValueChanged<SortResult>? onSubmitted;

  @override
  State<SortOrderView> createState() => _SortOrderViewState();
}

class _SortOrderViewState extends State<SortOrderView> {
  int? _selected;
  SortResult? _last;

  SortEngine get _e => widget.engine;

  void _tap(int index) {
    if (_e.completed) return;
    final sel = _selected;
    setState(() {
      if (sel == null) {
        if (!_e.isLocked(_e.order[index])) _selected = index;
      } else {
        if (sel != index) _e.swap(sel, index);
        _selected = null;
      }
    });
  }

  void _reorder(int from, int to) {
    // onReorderItem 已按移除后的下标调整 to，可直接交给引擎。
    setState(() {
      _e.move(from, to);
      _selected = null;
    });
  }

  void _submit() {
    setState(() {
      _last = _e.submit();
      _selected = null;
    });
    widget.onSubmitted?.call(_last!);
  }

  @override
  Widget build(BuildContext context) {
    final order = _e.order;
    final labels = {for (final i in _e.config.items) i.id: i.label};
    final done = _e.completed;
    final hints = <String>[
      if (_last != null && !done)
        for (final id in order)
          if (_last!.inPlace[id] == false && _e.hintFor(id) != null)
            _e.hintFor(id)!,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReorderableListView(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          physics: const NeverScrollableScrollPhysics(),
          onReorderItem: done ? (_, __) {} : _reorder,
          children: [
            for (var i = 0; i < order.length; i++)
              _tile(i, order[i], labels[order[i]] ?? order[i], done),
          ],
        ),
        if (done) const Text('全部在位！', textAlign: TextAlign.center),
        for (final h in hints) Text('提示：$h'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: done
                  ? null
                  : () => setState(() {
                        _e.reset();
                        _last = null;
                        _selected = null;
                      }),
              child: Text(widget.resetLabel),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: done ? null : _submit,
              child: Text(widget.submitLabel),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tile(int index, String id, String label, bool done) {
    final locked = _e.isLocked(id);
    final inPlace = _last?.inPlace[id];
    final selected = _selected == index;
    Color color = const Color(0xFFF3F3F3);
    if (inPlace == true) color = const Color(0xFFDFF5E1);
    if (inPlace == false) color = const Color(0xFFFFE3E0);
    return Padding(
      key: ValueKey('sort-$id'),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: selected
              ? const BorderSide(width: 2, color: Color(0xFF2962FF))
              : BorderSide.none,
        ),
        child: ListTile(
          onTap: () => _tap(index),
          title: Text(label),
          leading: locked ? const Icon(Icons.lock) : null,
          trailing: (locked || done)
              ? null
              : ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
        ),
      ),
    );
  }
}
