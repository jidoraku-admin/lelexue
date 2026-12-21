// CH-86（要求页 06）：听写「写完对字」。只按笔顺逐笔播放，让孩子对照自己纸上的字；
// 不做手写识别、不拍照、不判对错、不计时。数据沿用学习关笔顺（stroke-data-license-arphic.md）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

import '../domain/lesson_learn.dart';
import 'char_card_view.dart' show StrokePainter;

class StrokeCompareView extends StatefulWidget {
  const StrokeCompareView({super.key, required this.card});

  final CharCard card;

  @override
  State<StrokeCompareView> createState() => _StrokeCompareViewState();
}

class _StrokeCompareViewState extends State<StrokeCompareView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          700 * (widget.card.strokes.isEmpty ? 1 : widget.card.strokes.length),
    ),
  );

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    if (!c.hasStrokes) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('stroke-compare'),
      children: [
        const Text(
          '对照一下你写的字',
          style: TextStyle(fontSize: 16, color: LxColors.text),
        ),
        SizedBox(
          width: 180,
          height: 180,
          child: AnimatedBuilder(
            key: const ValueKey('stroke-compare-canvas'),
            animation: _ctl,
            builder: (_, _) => CustomPaint(
              painter: StrokePainter(c, _ctl.value, LxColors.text),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        LxButton.secondary(
          key: const ValueKey('stroke-compare-play'),
          label: '看笔顺',
          expand: false,
          onPressed: () => _ctl.forward(from: 0),
        ),
      ],
    );
  }
}
