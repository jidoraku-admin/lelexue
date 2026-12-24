import 'package:material_ui/material_ui.dart';

/// 一只手指加发光圈（EN-T-394）：教会玩法，只做操作引导，不设任何额外入口或次数限制。
/// [show] 为 true 时在 [child] 右下叠一只手指并给 child 加橙色光圈。
class FingerHint extends StatelessWidget {
  const FingerHint({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99FFA726),
                blurRadius: 12,
                spreadRadius: 3,
              ),
            ],
          ),
          child: child,
        ),
        const Positioned(
          right: -4,
          bottom: -14,
          child: IgnorePointer(
            key: ValueKey('finger-hint'),
            child: Icon(Icons.touch_app, size: 32, color: Colors.orange),
          ),
        ),
      ],
    );
  }
}
