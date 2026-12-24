// CH-138：一只手指加发光圈，教会玩法。第一次点击后由页面撤掉。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

class TapGuide extends StatefulWidget {
  const TapGuide({super.key, required this.label});

  final String label;

  @override
  State<TapGuide> createState() => _TapGuideState();
}

class _TapGuideState extends State<TapGuide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true, count: 6);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: LxColors.outline,
                  blurRadius: 6 + 12 * _c.value,
                  spreadRadius: 2 + 4 * _c.value,
                ),
              ],
            ),
            child: child,
          ),
          child: const Icon(Icons.touch_app, size: 28, color: LxColors.text),
        ),
        const SizedBox(width: 8),
        Text(
          widget.label,
          key: const ValueKey('tap-guide'),
          style: const TextStyle(color: LxColors.textSecondary),
        ),
      ],
    );
  }
}
