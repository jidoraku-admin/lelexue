import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game_kit/engines.dart';
import '../game_kit/game_kit.dart';
import 'game_submit_button.dart';

/// 排序玩法的渲染组件（S-21，game-kit.md §9）。
/// 只负责展示与交互，判定、锁定、提示全部由 [SortEngine] 完成；
/// 不读条目含义，不计分。支持拖动换位、点选两项互换，
/// 以及键盘：方向键上移/下移所选项，回车确认（§9.2 第 2 条）。
class SortOrderView extends StatefulWidget {
  const SortOrderView({
    super.key,
    required this.engine,
    this.submitLabel = '检查',
    this.resetLabel = '重来',
    this.wrongNotice = '还没全对，看看标红的位置再想想。',
    this.onSubmitted,
  });

  /// 已 start 的引擎。
  final SortEngine engine;
  final String submitLabel;
  final String resetLabel;

  /// 判错后的文字提示（只靠红绿底色，色觉障碍与读屏用户收不到）；具体提示仍是连错 3 次后才出。
  final String wrongNotice;

  /// 每次提交后回调（引擎本身也会上报）。
  final ValueChanged<SortResult>? onSubmitted;

  @override
  State<SortOrderView> createState() => _SortOrderViewState();
}

class _SortOrderViewState extends State<SortOrderView> {
  final FocusNode _focus = FocusNode(debugLabel: 'SortOrderView');
  int? _selected;
  SortResult? _last;

  SortEngine get _e => widget.engine;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _tap(int index) {
    _focus.requestFocus(); // 点选后键盘即可接手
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
    if (_e.completed) return;
    setState(() {
      _last = _e.submit();
      _selected = null;
    });
    widget.onSubmitted?.call(_last!);
  }

  /// 方向键移动所选项一格；回车提交。未选中时方向键不动作。
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || _e.completed) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (event is KeyDownEvent) _submit();
      return KeyEventResult.handled;
    }
    final up = key == LogicalKeyboardKey.arrowUp;
    if (!up && key != LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored;
    }
    final sel = _selected;
    if (sel == null) return KeyEventResult.ignored;
    final to = sel + (up ? -1 : 1);
    final id = _e.order[sel];
    setState(() {
      if (_e.move(sel, to)) _selected = _e.order.indexOf(id);
    });
    return KeyEventResult.handled;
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
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Column(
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
          if (done)
            Semantics(
              liveRegion: true,
              child: const Text('全部在位！', textAlign: TextAlign.center),
            ),
          if (_last != null && !done && hints.isEmpty)
            Semantics(
              liveRegion: true,
              child: Text(widget.wrongNotice, textAlign: TextAlign.center),
            ),
          for (final h in hints)
            Semantics(liveRegion: true, child: Text('提示：$h')),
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
              GameSubmitButton(
                onPressed: done ? null : _submit,
                label: widget.submitLabel,
              ),
            ],
          ),
        ],
      ),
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
          selected: selected,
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
