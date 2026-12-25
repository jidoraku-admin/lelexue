import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

/// C-IN-87：放错类型的零件，共通拖拽组件会静默弹回。这里在化学适配层监听指针，
/// 零件被放到不收这一类的槽时，说出「这一处要放哪一类」。不改共通代码。
const Map<String, String> kBuildKindNames = {
  'vessel': '容器（水槽、试管等）',
  'feed': '导气管口',
  'stopper': '塞子',
  'collector': '集气瓶',
  'support': '支架',
  'heater': '加热装置',
};

/// 槽位 [slot] 要放哪一类零件的说明文字。
String slotKindText(DragSlot slot, List<DragPart> parts) {
  final names = <String>[];
  for (final k in slot.acceptsKind) {
    final known = kBuildKindNames[k];
    if (known != null) {
      names.add(known);
    } else {
      final p = parts.where((p) => p.kind == k).firstOrNull;
      names.add(p == null ? '同类零件' : '同类零件（如「${p.label ?? p.id}」）');
    }
  }
  return names.join('或');
}

/// 包住 DragBuildView，零件放错类型时回调 [onWrongKind]（提示文字）。
class WrongKindHintListener extends StatefulWidget {
  const WrongKindHintListener({
    super.key,
    required this.engine,
    required this.onWrongKind,
    required this.child,
  });

  final DragBuildEngine engine;
  final ValueChanged<String> onWrongKind;
  final Widget child;

  @override
  State<WrongKindHintListener> createState() => _WrongKindHintListenerState();
}

class _WrongKindHintListenerState extends State<WrongKindHintListener> {
  String? _heldPart;

  String? _keyedAt(Offset global, String prefix) {
    String? found;
    void visit(Element e) {
      if (found != null) return;
      final k = e.widget.key;
      if (k is ValueKey<String> && k.value.startsWith(prefix)) {
        final ro = e.renderObject;
        if (ro is RenderBox && ro.hasSize && ro.attached) {
          final r = ro.localToGlobal(Offset.zero) & ro.size;
          if (r.contains(global)) {
            found = k.value.substring(prefix.length);
            return;
          }
        }
      }
      e.visitChildren(visit);
    }

    context.visitChildElements(visit);
    return found;
  }

  void _down(PointerDownEvent e) {
    final part = _keyedAt(e.position, 'part-');
    _heldPart =
        part ??
        (_keyedAt(e.position, 'slot-') != null
            ? widget.engine.selectedPart
            : null);
  }

  void _up(PointerUpEvent e) {
    final partId = _heldPart;
    _heldPart = null;
    if (partId == null) return;
    final slotId = _keyedAt(e.position, 'slot-');
    if (slotId == null) return;
    final c = widget.engine.config;
    final slot = c.slots.where((s) => s.id == slotId).firstOrNull;
    final part = c.parts.where((p) => p.id == partId).firstOrNull;
    if (slot == null || part == null) return;
    if (slot.acceptsKind.contains(part.kind) ||
        widget.engine.isLocked(slotId)) {
      return;
    }
    widget.onWrongKind(
      '「${part.label ?? part.id}」放不到这里：这一处要放${slotKindText(slot, c.parts)}。',
    );
  }

  @override
  Widget build(BuildContext context) =>
      Listener(onPointerDown: _down, onPointerUp: _up, child: widget.child);
}
