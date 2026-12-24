// Boss 形象：一个圆脸小怪，血量减少时抖一下并闪红（PH-IN-81 ⑤）。
// 纯绘制，无文案；由各章 Boss 页放在血条上方。
import 'package:material_ui/material_ui.dart';

class BossFigure extends StatefulWidget {
  const BossFigure({super.key, required this.hp, required this.maxHp});

  final int hp;
  final int maxHp;

  @override
  State<BossFigure> createState() => _BossFigureState();
}

class _BossFigureState extends State<BossFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(BossFigure old) {
    super.didUpdateWidget(old);
    if (widget.hp < old.hp) _ctl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final low = widget.hp * 2 <= widget.maxHp;
    return AnimatedBuilder(
      animation: _ctl,
      builder: (context, _) {
        final t = _ctl.value;
        final hurt = t > 0 && t < 1;
        final dx = hurt ? 10 * (1 - t) * ((t * 24) % 2 < 1 ? 1 : -1) : 0.0;
        return Center(
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Container(
              key: const Key('boss-figure'),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hurt ? const Color(0xFFE57373) : const Color(0xFF7E57C2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var i = 0; i < 2; i++)
                    Container(
                      width: low ? 10 : 14,
                      height: low ? 4 : 14,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFFFFF),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
