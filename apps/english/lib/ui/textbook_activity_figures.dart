import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/textbook_activity.dart';

/// 数身体部位的配图（EN-T-511）：自绘，被问的部位用橙色画出来，数量取自
/// [activityFigureCounts]，和题目答案同一个来源，数得清、不会和题目不一致。
class PartsFigure extends StatelessWidget {
  const PartsFigure({super.key, required this.who, required this.part});

  final String who;
  final String part;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    height: 150,
    child: CustomPaint(
      painter: PartsPainter(who: who, part: part),
    ),
  );
}

class PartsPainter extends CustomPainter {
  PartsPainter({required this.who, required this.part});

  final String who;
  final String part;

  static const _hi = Color(0xFFFB8C00);
  static const _base = Color(0xFF546E7A);

  int _n(String p) => activityFigureCounts[who]?[p] ?? 0;
  Color _c(String p) => p == part ? _hi : _base;

  @override
  void paint(Canvas canvas, Size size) {
    switch (who) {
      case 'spider':
        _spider(canvas, size);
      case 'bee':
        _bee(canvas, size);
      case 'child':
        _child(canvas, size);
    }
  }

  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  Paint _fill(Color c) => Paint()..color = c;

  void _legs(Canvas canvas, Offset c, double r, int n, Color color) {
    final perSide = (n / 2).ceil();
    for (var i = 0; i < n; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final k = i ~/ 2;
      final y = c.dy + (k - (perSide - 1) / 2) * 20;
      final p0 = Offset(
        c.dx + side * r * 0.8,
        c.dy + (k - (perSide - 1) / 2) * 6,
      );
      final p1 = Offset(c.dx + side * (r + 26), y - 10);
      final p2 = Offset(c.dx + side * (r + 46), y + 14);
      canvas.drawLine(p0, p1, _line(color, 4));
      canvas.drawLine(p1, p2, _line(color, 4));
    }
  }

  void _spider(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    _legs(canvas, c, 22, _n('legs'), _c('legs'));
    canvas.drawCircle(c, 22, _fill(const Color(0xFF37474F)));
    canvas.drawCircle(
      Offset(c.dx, c.dy - 24),
      11,
      _fill(const Color(0xFF37474F)),
    );
  }

  void _bee(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2 + 6);
    _legs(canvas, Offset(c.dx, c.dy + 4), 22, _n('legs'), _c('legs'));
    final wings = _n('wings');
    for (var i = 0; i < wings; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final k = i ~/ 2;
      final w = Offset(c.dx + side * (18 + k * 26), c.dy - 34 - k * 4);
      canvas.save();
      canvas.translate(w.dx, w.dy);
      canvas.rotate(side * (0.5 + k * 0.5));
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 40),
        _fill(_c('wings').withValues(alpha: 0.55)),
      );
      canvas.restore();
    }
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 62, height: 44),
      _fill(const Color(0xFFFDD835)),
    );
    for (final dx in [-8.0, 6.0]) {
      canvas.drawLine(
        Offset(c.dx + dx, c.dy - 18),
        Offset(c.dx + dx, c.dy + 18),
        _line(const Color(0xFF212121), 5),
      );
    }
    canvas.drawCircle(
      Offset(c.dx - 34, c.dy),
      13,
      _fill(const Color(0xFF424242)),
    );
  }

  void _child(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final head = Offset(cx, 32);
    canvas.drawCircle(head, 26, _fill(const Color(0xFFFFE0B2)));
    if (part == 'head') {
      canvas.drawCircle(head, 26, _line(_hi, 4));
    }
    final eyes = _n('eyes');
    for (var i = 0; i < eyes; i++) {
      final x = head.dx + (i - (eyes - 1) / 2) * 20;
      canvas.drawCircle(Offset(x, head.dy - 3), 5, _fill(_c('eyes')));
    }
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, head.dy + 8), width: 20, height: 12),
      0.2,
      2.7,
      false,
      _line(const Color(0xFF8D6E63), 2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 22, 60, 44, 42),
        const Radius.circular(10),
      ),
      _fill(const Color(0xFF64B5F6)),
    );
    for (final side in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(cx + side * 10, 102),
        Offset(cx + side * 14, 124),
        _line(const Color(0xFF455A64), 6),
      );
    }
    // 脚趾：每只脚 toes/2 个小圆，被问时橙色。
    final toes = _n('toes');
    final per = toes ~/ 2;
    for (var f = 0; f < 2; f++) {
      final side = f == 0 ? -1.0 : 1.0;
      final fx = cx + side * 34;
      for (var i = 0; i < per; i++) {
        canvas.drawCircle(
          Offset(fx + (i - (per - 1) / 2) * 7.5, 136),
          3.4,
          _fill(_c('toes')),
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: Offset(fx, 128), width: 30, height: 10),
        _fill(const Color(0xFFFFE0B2)),
      );
    }
    // 脚趾靠近身体的位置补两条连接线，让脚和腿连起来。
    canvas.drawLine(
      Offset(cx - 14, 124),
      Offset(cx - 34, 128),
      _line(const Color(0xFF455A64), 3),
    );
    canvas.drawLine(
      Offset(cx + 14, 124),
      Offset(cx + 34, 128),
      _line(const Color(0xFF455A64), 3),
    );
  }

  @override
  bool shouldRepaint(PartsPainter old) => old.who != who || old.part != part;
}

/// 数人数：画 n 个小人，一排排放好，数得清。
class ChildrenFigure extends StatelessWidget {
  const ChildrenFigure({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 6,
    runSpacing: 6,
    children: [
      for (var i = 0; i < count; i++)
        Icon(
          Icons.person,
          key: ValueKey('activity-child-$i'),
          size: 40,
          color: Color.lerp(
            const Color(0xFF42A5F5),
            const Color(0xFFEC407A),
            (i % 3) / 2,
          ),
        ),
    ],
  );
}

/// 补齐数列的数列条：空位用问号占位。
class SequenceStrip extends StatelessWidget {
  const SequenceStrip({super.key, required this.seq, this.filled});

  final List<int?> seq;

  /// 答对后填进空位的数。
  final int? filled;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var i = 0; i < seq.length; i++)
        Container(
          key: ValueKey('activity-seq-$i'),
          width: 48,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: seq[i] == null && filled == null
                ? const Color(0xFFFFF3E0)
                : Colors.white,
            border: Border.all(
              color: seq[i] == null ? const Color(0xFFFB8C00) : Colors.blue,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            seq[i]?.toString() ?? (filled?.toString() ?? '?'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
    ],
  );
}

/// 听做活动的动作图标（只当配图，不考动作词的拼写）。
IconData actionIcon(String action) => switch (action) {
  'run' => Icons.directions_run,
  'sleep' => Icons.bedtime,
  'sing' => Icons.music_note,
  'hop' => Icons.arrow_upward,
  'swim' => Icons.pool,
  _ => Icons.play_arrow,
};

double bounceFor(String action, double t) => switch (action) {
  'hop' => -18 * sin(t * pi).abs(),
  'swim' => 6 * sin(t * 2 * pi),
  'run' => 8 * sin(t * 4 * pi),
  'sing' => -6 * sin(t * 2 * pi).abs(),
  _ => 0,
};
