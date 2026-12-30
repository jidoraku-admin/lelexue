// CH-72：生字卡翻页与操作按钮改共通 v2 LxButton。
import 'package:material_ui/material_ui.dart';

import 'package:shared/widgets/widgets.dart'
    show LxButton, LxCard, LxColors, LxIconButton;

import '../data/char_voice.dart';
import '../domain/lesson_learn.dart';
import 'workshop_bridge_page.dart';

/// CH-73：一字一页生字卡。拼音、喇叭、部首、笔画数、结构、分步笔顺、释义、组词。
/// 没有笔顺数据时回退静态大字（不报错、不显示笔顺按钮）。
class CharCardPager extends StatefulWidget {
  const CharCardPager({
    super.key,
    required this.cards,
    this.onSpeak,
    this.hint,
  });

  final List<CharCard> cards;

  /// 整屏提示句（「甲可以组成「甲乙」；丙可以组成「丙丁」。」）；只显示当前字那一句。
  final String? hint;

  /// 取出以 [char] 开头的那一句；没有就返回 null。
  static String? hintForChar(String? hint, String char) {
    if (hint == null) return null;
    for (final part in hint.split(RegExp(r'[；;。]'))) {
      final t = part.trim();
      if (t.startsWith(char)) return '$t。';
    }
    return null;
  }

  /// 点喇叭时回调；没有读音资源（为空）时喇叭置灰。
  final void Function(String char)? onSpeak;

  @override
  State<CharCardPager> createState() => _CharCardPagerState();
}

class _CharCardPagerState extends State<CharCardPager> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.cards[_i];
    return Column(
      key: const ValueKey('char-card-pager'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '第 ${_i + 1} / ${widget.cards.length} 个字',
          key: const ValueKey('char-card-index'),
          style: const TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 8),
        CharCardView(
          key: ValueKey('char-card-${c.char}'),
          card: c,
          onSpeak: widget.onSpeak,
        ),
        if (CharCardPager.hintForChar(widget.hint, c.char) case final h?) ...[
          const SizedBox(height: 8),
          Text(
            h,
            key: const ValueKey('char-card-hint'),
            style: const TextStyle(fontSize: 15, color: LxColors.text),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: LxButton.secondary(
                key: const ValueKey('char-card-prev'),
                label: '上一字',
                onPressed: _i == 0 ? null : () => setState(() => _i--),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              // 禁用的主按钮是半透明底白字、看不到字；最后一字改用深字次按钮。
              child: _i >= widget.cards.length - 1
                  ? const LxButton.secondary(
                      key: ValueKey('char-card-next'),
                      label: '下一字',
                      onPressed: null,
                    )
                  : LxButton.primary(
                      key: const ValueKey('char-card-next'),
                      label: '下一字',
                      onPressed: () => setState(() => _i++),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

class CharCardView extends StatefulWidget {
  const CharCardView({
    super.key,
    required this.card,
    this.onSpeak,
    this.showStrokes = true,
  });

  final CharCard card;

  /// 为 false 时不画笔顺动画与按钮（听写页另有 StrokeCompareView）。
  final bool showStrokes;
  final void Function(String char)? onSpeak;

  @override
  State<CharCardView> createState() => _CharCardViewState();
}

class _CharCardViewState extends State<CharCardView>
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

  Widget _chip(String text, Key k) => Padding(
    padding: const EdgeInsets.only(right: 12, bottom: 4),
    child: Text(
      text,
      key: k,
      style: const TextStyle(fontSize: 15, color: LxColors.text),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    const color = LxColors.text;
    return LxCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                c.pinyin,
                key: const ValueKey('char-card-pinyin'),
                style: const TextStyle(fontSize: 22, color: LxColors.text),
              ),
              if (CharVoice.hasVoice(c.char) && CharVoice.hasReading(c.pinyin))
                LxIconButton(
                  key: const ValueKey('char-card-speak'),
                  tooltip: widget.onSpeak == null ? '读音录音还没准备好' : '听读音',
                  icon: Icons.volume_up,
                  onPressed: widget.onSpeak == null
                      ? null
                      : () {
                          CharVoice.rememberReading(c.char, c.pinyin);
                          widget.onSpeak!(c.char);
                        },
                ),
            ],
          ),
          if (widget.showStrokes)
            Center(
              child: SizedBox(
                width: 160,
                height: 160,
                child: c.hasStrokes
                    ? AnimatedBuilder(
                        key: const ValueKey('char-card-strokes'),
                        animation: _ctl,
                        builder: (_, _) => CustomPaint(
                          painter: StrokePainter(c, _ctl.value, color),
                          child: Center(
                            child: Opacity(
                              opacity: 0.12,
                              child: Text(
                                c.char,
                                style: const TextStyle(
                                  fontSize: 120,
                                  color: LxColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          c.char,
                          key: const ValueKey('char-card-static'),
                          style: const TextStyle(
                            fontSize: 120,
                            color: LxColors.text,
                          ),
                        ),
                      ),
              ),
            ),
          if (widget.showStrokes && c.hasStrokes)
            Center(
              child: LxButton.secondary(
                key: const ValueKey('char-card-play'),
                label: '看笔顺',
                expand: false,
                onPressed: () => _ctl.forward(from: 0),
              ),
            ),
          Wrap(
            children: [
              // CH-94：教材没有部首讲法，字卡不再显示「部首」标签（数据字段保留）。
              _chip(
                '笔画：${c.strokeCount} 画',
                const ValueKey('char-card-strokecount'),
              ),
              _chip('结构：${c.structure}', const ValueKey('char-card-structure')),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '意思：${c.meaning}',
            key: const ValueKey('char-card-meaning'),
            style: const TextStyle(fontSize: 16, color: LxColors.text),
          ),
          if (c.words.isNotEmpty)
            Text(
              '组词：${c.words.join('、')}',
              key: const ValueKey('char-card-words'),
              style: const TextStyle(fontSize: 16, color: LxColors.text),
            ),
          if (c.workshop != null)
            Center(
              child: LxButton.primary(
                key: const ValueKey('char-card-bridge'),
                label: '用部件拼一拼',
                expand: false,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WorkshopBridgePage(card: c),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 按进度逐笔描出笔顺折线（1024 方格坐标，y 轴向上，这里翻转）。
class StrokePainter extends CustomPainter {
  StrokePainter(this.card, this.t, this.color);

  final CharCard card;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final n = card.strokes.length;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset map(List<double> p) =>
        Offset(p[0] / 1024 * size.width, (900 - p[1]) / 1024 * size.height);
    final shown = t * n;
    for (var k = 0; k < n && k < shown.ceil(); k++) {
      final pts = card.strokes[k];
      if (pts.length < 2) continue;
      final frac = (shown - k).clamp(0.0, 1.0);
      final path = Path()..moveTo(map(pts[0]).dx, map(pts[0]).dy);
      final segs = pts.length - 1;
      for (var s = 0; s < segs; s++) {
        final lo = s / segs, hi = (s + 1) / segs;
        if (frac <= lo) break;
        final f = ((frac - lo) / (hi - lo)).clamp(0.0, 1.0);
        final e = Offset.lerp(map(pts[s]), map(pts[s + 1]), f)!;
        path.lineTo(e.dx, e.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(StrokePainter old) => old.t != t || old.card != card;
}
