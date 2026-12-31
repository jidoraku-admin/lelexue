import 'dart:math';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import 'textbook_activity_figures.dart';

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
    'cousin': 'cousin',
  };

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          key: const Key('figure-family-tree'),
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const _Trunk(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final w in rows[r])
                    Column(
                      children: [
                        _avatar(avatarOf[w]!, 52),
                        const SizedBox(height: 2),
                        Text(
                          w,
                          style: _ts(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: LxColors.text,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Trunk extends StatelessWidget {
  const _Trunk();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(width: 3, height: 10, color: const Color(0xFF8D6E63)),
      FractionallySizedBox(
        widthFactor: 0.7,
        child: Container(height: 3, color: const Color(0xFF8D6E63)),
      ),
      Container(width: 3, height: 6, color: const Color(0xFF8D6E63)),
    ],
  );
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
    Widget one(String who, String part, String label) => SizedBox(
      width: 104,
      child: Column(
        children: [
          SizedBox(
            width: 104,
            height: 65,
            child: FittedBox(
              child: PartsFigure(who: who, part: part),
            ),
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
        spacing: 12,
        runSpacing: 8,
        children: [
          one('bee', 'legs', 'bee\n6 legs'),
          one('spider', 'legs', 'spider\n8 legs'),
          one('child', 'eyes', 'child\n2 eyes'),
        ],
      ),
    );
  }
}

/// 带共通字体族的文字样式（所有 TextStyle 都要带字体族）。
TextStyle _ts({double? fontSize, FontWeight? fontWeight, Color? color}) =>
    TextStyle(
      fontFamily: LxTheme.fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
