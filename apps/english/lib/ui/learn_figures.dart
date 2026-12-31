import 'dart:math';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';

/// 「学」页里需要精确、带文字的配图（代码画，不靠图片）：对话气泡、思维导图、家庭树、混色、
/// 色块、身体部位、7:00 钟面。按「课号 + 屏号（从 1 数）」取，没有就返回 null，走原来的配图。
Widget? learnFigureFor(String lessonId, int screenNo) {
  switch ('$lessonId#$screenNo') {
    case 'u1-a#3':
      return const DialogueFigure(
        lines: [
          FigureLine("What's your name?", left: true),
          FigureLine("I'm Mike.", left: false),
        ],
      );
    case 'u1-b#3':
      return const DialogueFigure(
        lines: [
          FigureLine('Nice to meet you.', left: true),
          FigureLine('Nice to meet you too.', left: false),
        ],
      );
    case 'u2-a#5':
      return const DialogueFigure(
        lines: [FigureLine('How are you?', left: true)],
      );
    case 'u2-c#5':
      return const DialogueFigure(
        lines: [
          FigureLine('How do you do?', left: true),
          FigureLine('How are you?', left: true),
          FigureLine('Nice to meet you.', left: false),
        ],
      );
    case 'u1-c#5':
      return const MindMapFigure(
        center: 'Make friends',
        branches: ['say Hi', 'say Bye', 'smile', 'listen', 'help', 'share'],
      );
    case 'u2-c#6':
      return const FamilyTreeFigure();
    case 'u5-a#5':
      return const ColorMixFigure();
    case 'u5-c#4':
      return const ColorChipsFigure(
        chips: [('green', Color(0xFF43A047)), ('orange', Color(0xFFFB8C00))],
      );
    case 'u3-a#5':
      return const PicsFigure(
        items: [('come-in', 'Come in.'), ('pat-dog', 'I like your dog.')],
      );
    case 'u4-b#4':
      return const PicsFigure(
        items: [('water-flowers', 'We can water the flowers.')],
      );
    case 'u5-c#8':
      return const PicsFigure(
        items: [
          ('turn-around', 'Turn around.'),
          ('touch-ground', 'Touch the ground.'),
          ('jump', 'Jump up and down.'),
        ],
      );
    case 'u6-b#7':
      return const _PartsRow();
    case 'u6-c#2':
    case 'u6-c#3':
      return const ClockFigure(hour: 7);
  }
  return null;
}

Widget _avatar(String word, double size) => ClipOval(
  child: Container(
    width: size,
    height: size,
    color: const Color(0xFFFFF3E0),
    child: SvgPicture.asset(
      'assets/art/pep/words/$word.svg',
      bundle: englishBundle,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    ),
  ),
);

class FigureLine {
  const FigureLine(this.text, {required this.left});
  final String text;
  final bool left;
}

/// 对话气泡图：左边是女孩、右边是男孩，每句话一个气泡，指向说话的人。
class DialogueFigure extends StatelessWidget {
  const DialogueFigure({super.key, required this.lines});
  final List<FigureLine> lines;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          key: const Key('figure-dialogue'),
          children: [
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: l.left
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (l.left) _avatar('girl', 56),
                    if (l.left) const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: l.left
                              ? const Color(0xFFE3F2FD)
                              : const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          l.text,
                          style: _ts(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: LxColors.text,
                          ),
                        ),
                      ),
                    ),
                    if (!l.left) const SizedBox(width: 8),
                    if (!l.left) _avatar('boy', 56),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 思维导图：中间一个圆角框，周围一圈小框，连线从中心发出。
class MindMapFigure extends StatelessWidget {
  const MindMapFigure({
    super.key,
    required this.center,
    required this.branches,
  });
  final String center;
  final List<String> branches;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        key: const Key('figure-mindmap'),
        width: 420,
        height: 260,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            final cx = w / 2, cy = h / 2;
            final rx = w / 2 - 56, ry = h / 2 - 22;
            final pts = <Offset>[
              for (var i = 0; i < branches.length; i++)
                Offset(
                  cx + rx * cos(-pi / 2 + 2 * pi * i / branches.length),
                  cy + ry * sin(-pi / 2 + 2 * pi * i / branches.length),
                ),
            ];
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LinesPainter(Offset(cx, cy), pts),
                  ),
                ),
                for (var i = 0; i < pts.length; i++)
                  Positioned(
                    left: pts[i].dx - 48,
                    top: pts[i].dy - 17,
                    width: 96,
                    height: 34,
                    child: _box(branches[i], const Color(0xFFE8F5E9), 16),
                  ),
                Positioned(
                  left: cx - 62,
                  top: cy - 24,
                  width: 124,
                  height: 48,
                  child: _box(center, const Color(0xFFFFE0B2), 18),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _box(String t, Color color, double size) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          t,
          style: _ts(
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: LxColors.text,
          ),
        ),
      ),
    ),
  );
}

class _LinesPainter extends CustomPainter {
  _LinesPainter(this.c, this.pts);
  final Offset c;
  final List<Offset> pts;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF90A4AE)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final o in pts) {
      canvas.drawLine(c, o, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LinesPainter old) => false;
}

/// 家庭树：三层，上层爷爷奶奶，中层爸妈叔姨，下层我和兄姐表亲。头像位先用现有词图，之后换专画头像。
class FamilyTreeFigure extends StatelessWidget {
  const FamilyTreeFigure({super.key});

  static const rows = <List<String>>[
    ['grandfather', 'grandmother'],
    ['father', 'mother', 'uncle', 'aunt'],
    ['me', 'brother', 'sister', 'cousin'],
  ];

  /// 头像位的资源：词 → assets/art/pep/words 下的名字；专画头像到位后改这里。
  static const avatarOf = <String, String>{
    'grandfather': 'grandfather',
    'grandmother': 'grandmother',
    'father': 'father',
    'mother': 'mother',
    'uncle': 'uncle',
    'aunt': 'aunt',
    'me': 'me',
    'brother': 'brother',
    'sister': 'sister',
    'cousin': 'boy', // 一个人；专画头像到位后换
  };

  /// 每个人的位置：横向占宽度的比例，纵向第几行。
  static const _pos = <String, (double, int)>{
    'grandfather': (0.17, 0),
    'grandmother': (0.57, 0),
    'father': (0.125, 1),
    'mother': (0.375, 1),
    'uncle': (0.625, 1),
    'aunt': (0.875, 1),
    'me': (0.06, 2),
    'brother': (0.26, 2),
    'sister': (0.46, 2),
    'cousin': (0.75, 2),
  };

  /// 夫妻（画横线）与各自的孩子（从夫妻线中点往下分叉）。
  static const _couples = <(String, String, List<String>)>[
    ('grandfather', 'grandmother', ['father', 'uncle']),
    ('father', 'mother', ['me', 'brother', 'sister']),
    ('uncle', 'aunt', ['cousin']),
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final narrow = w < 420;
            final av = narrow ? 44.0 : 52.0;
            final rowGap = narrow ? 104.0 : 116.0;
            final cw = narrow ? 84.0 : 112.0;
            Offset top(String n) {
              final p = _pos[n]!;
              return Offset(p.$1 * w, p.$2 * rowGap);
            }

            return SizedBox(
              key: const Key('figure-family-tree'),
              width: w,
              height: 2 * rowGap + av + 36,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TreeLinesPainter(
                        tops: {for (final n in _pos.keys) n: top(n)},
                        couples: _couples,
                        avatar: av,
                        rowGap: rowGap,
                      ),
                    ),
                  ),
                  for (final n in _pos.keys)
                    Positioned(
                      left: top(n).dx - cw / 2,
                      top: top(n).dy,
                      width: cw,
                      child: Column(
                        children: [
                          _avatar(avatarOf[n]!, av),
                          const SizedBox(height: 2),
                          Text(
                            n,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            style: _ts(
                              fontSize: narrow ? 12 : 15,
                              fontWeight: FontWeight.w700,
                              color: LxColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TreeLinesPainter extends CustomPainter {
  _TreeLinesPainter({
    required this.tops,
    required this.couples,
    required this.avatar,
    required this.rowGap,
  });
  final Map<String, Offset> tops;
  final List<(String, String, List<String>)> couples;
  final double avatar;
  final double rowGap;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final half = avatar / 2;
    for (final (a, b, kids) in couples) {
      final pa = tops[a]!;
      final pb = tops[b]!;
      final cy = pa.dy + half;
      // 夫妻：头像之间一条横线。
      canvas.drawLine(Offset(pa.dx + half, cy), Offset(pb.dx - half, cy), line);
      final mid = (pa.dx + pb.dx) / 2;
      final bus = pa.dy + rowGap - 14;
      canvas.drawLine(Offset(mid, cy), Offset(mid, bus), line);
      final xs = [for (final k in kids) tops[k]!.dx];
      final lo = [mid, ...xs].reduce(min);
      final hi = [mid, ...xs].reduce(max);
      canvas.drawLine(Offset(lo, bus), Offset(hi, bus), line);
      for (final k in kids) {
        final pk = tops[k]!;
        canvas.drawLine(Offset(pk.dx, bus), Offset(pk.dx, pk.dy), line);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TreeLinesPainter old) => false;
}

/// 混色图：红 + 蓝 = 紫。
class ColorMixFigure extends StatelessWidget {
  const ColorMixFigure({super.key});

  Widget _dot(Color c, String t) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(height: 4),
      Text(t, style: _ts(fontSize: 16, fontWeight: FontWeight.w700)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final op = _ts(fontSize: 32, fontWeight: FontWeight.w800);
    return Center(
      // 窄屏（360 宽）放不下时整体缩小，不溢出。
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          key: const Key('figure-color-mix'),
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(const Color(0xFFE53935), 'red'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('+', style: op),
            ),
            _dot(const Color(0xFF1E88E5), 'blue'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('=', style: op),
            ),
            _dot(const Color(0xFF8E24AA), 'purple'),
          ],
        ),
      ),
    );
  }
}

/// 色块：每个颜色一块，下面写英文名。
class ColorChipsFigure extends StatelessWidget {
  const ColorChipsFigure({super.key, required this.chips});
  final List<(String, Color)> chips;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        key: const Key('figure-color-chips'),
        spacing: 24,
        children: [
          for (final (name, c) in chips)
            Column(
              children: [
                Container(
                  width: 96,
                  height: 64,
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: _ts(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 钟面：整点，时针指 [hour]，分针指 12。
class ClockFigure extends StatelessWidget {
  const ClockFigure({super.key, required this.hour});
  final int hour;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        key: const Key('figure-clock'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 160,
            height: 160,
            child: CustomPaint(painter: _ClockPainter(hour)),
          ),
          Text(
            '$hour:00',
            style: _ts(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.hour);
  final int hour;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFF8E1));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF2B2118)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final tick = Paint()
      ..color = const Color(0xFF2B2118)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = -pi / 2 + i * pi / 6;
      canvas.drawLine(
        c + Offset(cos(a), sin(a)) * (r - 12),
        c + Offset(cos(a), sin(a)) * (r - 4),
        tick,
      );
    }
    Offset tip(double deg, double len) {
      final a = -pi / 2 + deg * pi / 180;
      return c + Offset(cos(a), sin(a)) * len;
    }

    canvas.drawLine(
      c,
      tip(0, r - 18),
      Paint()
        ..color = const Color(0xFF2B2118)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      c,
      tip((hour % 12) * 30, r * 0.55),
      Paint()
        ..color = const Color(0xFFE63946)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 6, Paint()..color = const Color(0xFF2B2118));
  }

  @override
  bool shouldRepaint(covariant _ClockPainter old) => old.hour != hour;
}

/// 数身体部位：蜜蜂六条腿、蜘蛛八条腿、孩子两只眼睛，复用练习里的自绘图。
class _PartsRow extends StatelessWidget {
  const _PartsRow();

  @override
  Widget build(BuildContext context) {
    Widget one(String who, String label) => SizedBox(
      width: 100,
      child: Column(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: CustomPaint(painter: _LearnPartsPainter(who)),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: _ts(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return Center(
      child: Wrap(
        key: const Key('figure-parts'),
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          one('bee', 'bee\n6 legs'),
          one('spider', 'spider\n8 legs'),
          one('child', 'child\n2 eyes'),
        ],
      ),
    );
  }
}

/// 学页身体部位图：蜜蜂（6 条腿都长在胸部）、蜘蛛（8 条腿长在头胸部）、
/// 孩子（有头、胳膊、手、腿、鞋，眼睛用橙圈标出）。画在 150×150 的方格里。
class _LearnPartsPainter extends CustomPainter {
  _LearnPartsPainter(this.who);
  final String who;

  static const _hi = Color(0xFFFB8C00);
  static const _dark = Color(0xFF37474F);

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  Paint _fill(Color c) => Paint()..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 150, size.height / 150);
    switch (who) {
      case 'bee':
        _bee(canvas);
      case 'spider':
        _spider(canvas);
      default:
        _child(canvas);
    }
    canvas.restore();
  }

  void _bee(Canvas canvas) {
    // 头在左，胸在中，腹在右；六条腿都从胸的下沿长出来（每侧前、中、后各一条）。
    const thorax = Offset(62, 78);
    final legs = _stroke(_hi, 5);
    for (var i = 0; i < 3; i++) {
      final x = 50.0 + i * 12;
      final foot = Offset(x + (i - 1) * 14, 128);
      canvas.drawLine(Offset(x, 94), Offset(x + (i - 1) * 4, 112), legs);
      canvas.drawLine(Offset(x + (i - 1) * 4, 112), foot, legs);
      // 另一侧的腿稍错开，看上去是六条。
      final x2 = x + 8;
      canvas.drawLine(Offset(x2, 94), Offset(x2 + (i - 1) * 4, 110), legs);
      canvas.drawLine(
        Offset(x2 + (i - 1) * 4, 110),
        Offset(x2 + (i - 1) * 14, 126),
        legs,
      );
    }
    // 翅膀
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(66, 42), width: 26, height: 44),
      _fill(const Color(0xFF90CAF9).withValues(alpha: 0.75)),
    );
    // 腹（有条纹）、胸、头
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(106, 82), width: 66, height: 46),
      _fill(const Color(0xFFFDD835)),
    );
    for (final dx in [98.0, 112.0, 124.0]) {
      canvas.drawLine(
        Offset(dx, 64),
        Offset(dx, 100),
        _stroke(const Color(0xFF212121), 5),
      );
    }
    canvas.drawCircle(thorax, 22, _fill(const Color(0xFFFFC107)));
    canvas.drawCircle(const Offset(30, 74), 14, _fill(const Color(0xFF424242)));
    canvas.drawCircle(const Offset(26, 70), 3, _fill(Colors.white));
    canvas.drawLine(
      const Offset(26, 62),
      const Offset(20, 46),
      _stroke(const Color(0xFF424242), 3),
    );
    canvas.drawLine(
      const Offset(34, 62),
      const Offset(38, 46),
      _stroke(const Color(0xFF424242), 3),
    );
  }

  void _spider(Canvas canvas) {
    const c = Offset(75, 78);
    final legs = _stroke(_hi, 4.5);
    for (var i = 0; i < 8; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final k = i ~/ 2; // 0..3
      final y0 = 68.0 + k * 6;
      final knee = Offset(c.dx + side * 34, 44.0 + k * 22);
      final foot = Offset(c.dx + side * 58, 70.0 + k * 22);
      canvas.drawLine(Offset(c.dx + side * 10, y0), knee, legs);
      canvas.drawLine(knee, foot, legs);
    }
    canvas.drawCircle(const Offset(75, 100), 20, _fill(_dark));
    canvas.drawCircle(c, 14, _fill(_dark));
    canvas.drawCircle(const Offset(70, 74), 2.5, _fill(Colors.white));
    canvas.drawCircle(const Offset(80, 74), 2.5, _fill(Colors.white));
  }

  void _child(Canvas canvas) {
    const skin = Color(0xFFFFCC80);
    const shirt = Color(0xFF42A5F5);
    // 腿和鞋
    final leg = _stroke(const Color(0xFF5C6BC0), 9);
    canvas.drawLine(const Offset(65, 96), const Offset(63, 130), leg);
    canvas.drawLine(const Offset(85, 96), const Offset(87, 130), leg);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(59, 135), width: 22, height: 10),
      _fill(const Color(0xFF6D4C41)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(91, 135), width: 22, height: 10),
      _fill(const Color(0xFF6D4C41)),
    );
    // 胳膊和手
    final arm = _stroke(shirt, 8);
    canvas.drawLine(const Offset(54, 68), const Offset(34, 94), arm);
    canvas.drawLine(const Offset(96, 68), const Offset(116, 94), arm);
    canvas.drawCircle(const Offset(32, 98), 6, _fill(skin));
    canvas.drawCircle(const Offset(118, 98), 6, _fill(skin));
    // 身体
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(52, 60, 46, 42),
        const Radius.circular(12),
      ),
      _fill(shirt),
    );
    // 头：头发、脸、眼睛（橙圈）、嘴
    canvas.drawCircle(const Offset(75, 34), 24, _fill(const Color(0xFF5D4037)));
    canvas.drawCircle(const Offset(75, 38), 21, _fill(skin));
    for (final dx in [-8.0, 8.0]) {
      canvas.drawCircle(Offset(75 + dx, 36), 8.5, _stroke(_hi, 3));
      canvas.drawCircle(
        Offset(75 + dx, 36),
        3.5,
        _fill(const Color(0xFF212121)),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(75, 46), width: 14, height: 9),
      0.2,
      2.7,
      false,
      _stroke(const Color(0xFFD84315), 2.5),
    );
  }

  @override
  bool shouldRepaint(covariant _LearnPartsPainter old) => old.who != who;
}

/// 带共通字体族的文字样式（所有 TextStyle 都要带字体族）。
TextStyle _ts({double? fontSize, FontWeight? fontWeight, Color? color}) =>
    TextStyle(
      fontFamily: LxTheme.fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );

/// 句子配图：每张小图下面写对应的英文句子（图是 assets/art/pep/pics 下的 jpg）。
class PicsFigure extends StatelessWidget {
  const PicsFigure({super.key, required this.items});

  /// （图文件名，不含 .jpg；英文句子）
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final pic = items.length >= 3 ? 112.0 : 136.0;
    return Center(
      child: Wrap(
        key: const Key('figure-pics'),
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          for (final (name, caption) in items)
            SizedBox(
              width: pic + 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/art/pep/pics/$name.jpg',
                      bundle: englishBundle,
                      width: pic,
                      height: pic,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          SizedBox(width: pic, height: pic),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: _ts(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
