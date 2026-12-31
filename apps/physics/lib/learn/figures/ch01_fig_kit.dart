// 第 1 章代码配图共用的小件：画字、画箭头、画小车、一张图一个 Semantics、播放＋拖动时间条。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart' show LxColors, LxTheme;

const Color kFigInk = LxColors.text;
const Color kFigBlue = Color(0xFF1A66C8);
const Color kFigOrange = LxColors.brandEnd;
const Color kFigGreen = Color(0xFF157A3C);
const Color kFigRuler = Color(0xFFFFF3CD);
const Color kFigGround = Color(0xFFE6EAF4);

/// 去掉多余的 0：5.0 → 5，0.50 → 0.5。
String figNum(double v, [int digits = 2]) {
  final s = v.toStringAsFixed(digits);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}

/// 在 [at] 画字；[align] 为水平对齐：-1 左端、0 居中、1 右端落在 at.dx。
/// 给出 [maxX] 时整段字保持在 0..maxX 之内，不画出边。
void figText(
  Canvas canvas,
  String s,
  Offset at, {
  double size = 14,
  Color color = kFigInk,
  int align = 0,
  bool bold = false,
  double? maxX,
  Color? background,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        color: color,
        fontSize: size,
        height: 1.2,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var x = at.dx - (align < 0 ? 0 : (align == 0 ? tp.width / 2 : tp.width));
  if (maxX != null) x = x.clamp(0.0, math.max(0.0, maxX - tp.width));
  if (background != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3, at.dy - 1, tp.width + 6, tp.height + 2),
        const Radius.circular(3),
      ),
      Paint()..color = background,
    );
  }
  tp.paint(canvas, Offset(x, at.dy));
  tp.dispose();
}

Paint figStroke(Color c, [double w = 1.5]) => Paint()
  ..color = c
  ..strokeWidth = w
  ..style = PaintingStyle.stroke;

/// 从 [a] 指向 [b] 的箭头。
void figArrow(Canvas canvas, Offset a, Offset b, Color c, [double w = 2]) {
  final p = figStroke(c, w);
  canvas.drawLine(a, b, p);
  final ang = (b - a).direction;
  for (final d in const [2.6, -2.6]) {
    canvas.drawLine(b, b + Offset.fromDirection(ang + d, 7), p);
  }
}

void figDash(Canvas canvas, Offset a, Offset b, Color c, [double w = 1.5]) {
  final len = (b - a).distance;
  if (len == 0) return;
  final u = (b - a) / len;
  for (var d = 0.0; d < len; d += 8) {
    canvas.drawLine(a + u * d, a + u * math.min(d + 5, len), figStroke(c, w));
  }
}

/// 小车侧面，车头（右端）在 [front]，轮子落在 front.dy 这条线上。
void figCar(Canvas canvas, Offset front, Color c, {double w = 34}) {
  final x = front.dx - w;
  final y = front.dy;
  final body = Paint()..color = c;
  canvas.drawRRect(
    RRect.fromLTRBR(x, y - 13, front.dx, y - 4, const Radius.circular(3)),
    body,
  );
  canvas.drawRRect(
    RRect.fromLTRBR(
      x + w * .22,
      y - 21,
      x + w * .74,
      y - 11,
      const Radius.circular(4),
    ),
    body,
  );
  canvas.drawRect(
    Rect.fromLTRB(x + w * .32, y - 18.5, x + w * .65, y - 13),
    Paint()..color = Colors.white,
  );
  for (final k in const [.24, .76]) {
    canvas.drawCircle(Offset(x + w * k, y - 4), 4, Paint()..color = kFigInk);
  }
}

/// 一张图：固定高度、最宽 560 居中的画布，读屏只读一句 [label]。
class FigCanvas extends StatelessWidget {
  const FigCanvas({
    super.key,
    required this.label,
    required this.height,
    required this.painter,
  });
  final String label;
  final double height;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: '图：$label',
    child: ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ClipRect(
              child: CustomPaint(size: Size.infinite, painter: painter),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 读数文字：变化时读屏会播报。
class FigReadout extends StatelessWidget {
  const FigReadout(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Text(text, style: const TextStyle(fontSize: 16, height: 1.4)),
  );
}

/// 播放按钮＋可拖的时间条：0..1 的进度交给 [builder] 画图。点了才动，不循环、不闪烁。
/// 系统开启「减少动画」时，点播放直接到终点。
class FigPlayer extends StatefulWidget {
  const FigPlayer({
    super.key,
    required this.id,
    required this.builder,
    required this.valueLabel,
    this.initial = 0,
    this.duration = const Duration(seconds: 4),
    this.playLabel = '开动',
    this.divisions,
  });

  /// 控件 Key 的前缀：`<id>-play`、`<id>-slider`。
  final String id;
  final Widget Function(BuildContext context, double progress) builder;

  /// 时间条当前值的文字，如「4 s」。
  final String Function(double progress) valueLabel;
  final double initial;
  final Duration duration;
  final String playLabel;
  final int? divisions;

  @override
  State<FigPlayer> createState() => _FigPlayerState();
}

class _FigPlayerState extends State<FigPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: widget.initial,
    duration: widget.duration,
  );

  /// 有分格时，动画中途也停在格子上，图与读数始终是同一个值。
  double get _p {
    final n = widget.divisions;
    return n == null ? _c.value : (_c.value * n).round() / n;
  }

  void _play() {
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(FigPlayer old) {
    super.didUpdateWidget(old);
    _c.duration = widget.duration;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.builder(context, _p),
        Row(
          children: [
            TextButton.icon(
              key: Key('${widget.id}-play'),
              onPressed: _play,
              icon: const Icon(Icons.play_arrow),
              label: Text(widget.playLabel),
            ),
            Expanded(
              child: Slider(
                key: Key('${widget.id}-slider'),
                value: _p,
                divisions: widget.divisions,
                label: widget.valueLabel(_p),
                semanticFormatterCallback: widget.valueLabel,
                onChanged: (v) => _c.value = v,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 一排单选小按钮。
class FigChips extends StatelessWidget {
  const FigChips({
    super.key,
    required this.id,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });
  final String id;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: [
      for (var i = 0; i < labels.length; i++)
        ChoiceChip(
          key: Key('$id-$i'),
          label: Text(labels[i]),
          selected: selected == i,
          onSelected: (_) => onSelected(i),
        ),
    ],
  );
}
