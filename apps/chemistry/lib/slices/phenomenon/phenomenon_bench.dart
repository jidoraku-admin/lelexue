import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// C-IN-108 现象预测统一画面模板：由每一幕的 `look` 数据画出实验台，
/// 集气瓶、烧杯、试管、天平、石灰水变浑浊等都只换数据，不逐个手画。
/// 幕与幕之间用一次性过渡动画（颜色渐变、火焰长出、天平倾斜），没有循环动画。
class BenchLook {
  BenchLook(this.m);
  final Map<String, Object?> m;

  String s(String k, [String d = '']) => m[k] is String ? m[k]! as String : d;
  double n(String k, [double d = 0]) =>
      m[k] is num ? (m[k]! as num).toDouble() : d;
  bool b(String k) => m[k] == 1 || m[k] == true;
  List<String> list(String k) =>
      m[k] is List ? [for (final e in m[k]! as List) '$e'] : const [];
  List<double> nums(String k) => m[k] is List
      ? [for (final e in m[k]! as List) (e as num).toDouble()]
      : const [];
  BenchLook? get second => m['second'] is Map
      ? BenchLook(Map<String, Object?>.from(m['second']! as Map))
      : null;
  bool get has => m.isNotEmpty;
}

const _liq = <String, Color>{
  'water': Color(0xFFBFE3F2),
  'clear': Color(0xFFE6F4F8),
  'red': Color(0xFFE05A5A),
  'pink': Color(0xFFF2A9A9),
  'purple': Color(0xFF8B5CC8),
  'milky': Color(0xFFD6D4C6),
  'muddy': Color(0xFFB59A72),
  'muddy2': Color(0xFFC9B78F),
  'clear_top': Color(0xFFE6F4F8),
  'soda': Color(0xFFD9E8F0),
  'redgrad': Color(0xFFBFE3F2),
};
const _flame = <String, Color>{
  'pale': Color(0xFF7FB2F0),
  'violet': Color(0xFF7B4FE0),
  'orange': Color(0xFFF6A03C),
  'white': Color(0xFFFFF2B0),
};
const _sol = <String, Color>{
  'stone': Color(0xFF9AA0A6),
  'black': Color(0xFF2D3138),
  'white': Color(0xFFF7F7F2),
  'whitepan': Color(0xFFF7F7F2),
  'copper': Color(0xFFC96F3B),
  'redp': Color(0xFFB4362B),
  'ember': Color(0xFFE5482B),
  'redspeck': Color(0xFFD83A5E),
};
const _ink = Color(0xFF5B6770);

class PhenomenonBench extends StatelessWidget {
  const PhenomenonBench({super.key, required this.from, required this.to});
  final Map<String, Object?>? from;
  final Map<String, Object?> to;

  @override
  Widget build(BuildContext context) {
    final a = BenchLook(from ?? const {});
    final b = BenchLook(to);
    return TweenAnimationBuilder<double>(
      key: ValueKey(to),
      tween: Tween(begin: from == null ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      builder: (_, t, _) => CustomPaint(
        size: const Size(288, 192),
        painter: BenchPainter(a, b, t),
      ),
    );
  }
}

class BenchPainter extends CustomPainter {
  BenchPainter(this.a, this.b, this.t);
  final BenchLook a;
  final BenchLook b;
  final double t;

  double _lerp(double x, double y) => x + (y - x) * t;
  // 某个「有没有」特征的透明度：新幕有就渐入，上一幕有而新幕没有就渐出。
  double _fade(bool was, bool now) => now ? (was ? 1 : t) : (was ? 1 - t : 0);

  Paint get _stroke => Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 160);
    // 桌面
    canvas.drawRect(
      const Rect.fromLTWH(0, 146, 240, 14),
      Paint()..color = const Color(0xFFE9DFC9),
    );
    final v = b.s('v', 'none');
    final sec = b.second;
    if (b.b('cover')) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(8, 16, 224, 128),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0x22A5C8E0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(8, 16, 224, 128),
          const Radius.circular(10),
        ),
        _stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF9DB4C4),
      );
    }
    final bal = b.s('bal');
    final dx = sec != null || b.b('cover') ? -40.0 : 0.0;
    if (bal.isNotEmpty ||
        b.list('it').contains('mg') ||
        b.s('sol') == 'whitepan') {
      _balance(canvas);
    } else if (v == 'plate') {
      _plate(canvas);
    } else if (v == 'electro') {
      _electro(canvas);
    } else if (v == 'beaker' && b.m['candles'] != null) {
      _candles(canvas);
    } else {
      canvas.save();
      canvas.translate(sec != null ? 62 : 120 + dx * 0, 0);
      _vesselScene(canvas, b, a, main: true);
      canvas.restore();
      if (sec != null) {
        final aSec = a.second;
        canvas.save();
        canvas.translate(178, 0);
        if (sec.s('v') == 'candle') {
          _candle(
            canvas,
            0,
            126,
            _fade(aSec?.b('lit') ?? false, sec.b('lit')),
            smoke: !sec.b('lit'),
          );
        } else {
          _vesselScene(
            canvas,
            sec,
            aSec ?? BenchLook(const {}),
            main: false,
            small: true,
          );
        }
        canvas.restore();
        if (b.b('link') || b.s('v') == 'tube') _link(canvas, sec);
      }
    }
    canvas.restore();
  }

  // ---------- 通用器材 ----------

  Path _tubePath(double cx, double top, double bot, double w) {
    final r = w / 2;
    return Path()
      ..moveTo(cx - r, top)
      ..lineTo(cx - r, bot - r)
      ..arcToPoint(
        Offset(cx + r, bot - r),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(cx + r, top);
  }

  Path _bottlePath(double cx, double top, double bot, double w, double neck) =>
      Path()
        ..moveTo(cx - neck, top)
        ..lineTo(cx - neck, top + 14)
        ..lineTo(cx - w / 2, top + 28)
        ..lineTo(cx - w / 2, bot)
        ..lineTo(cx + w / 2, bot)
        ..lineTo(cx + w / 2, top + 28)
        ..lineTo(cx + neck, top + 14)
        ..lineTo(cx + neck, top);

  /// 集气瓶：直筒、广口，瓶口磨砂，盖一块玻璃片。
  Path _jarPath(double cx, double top, double bot, double w) => Path()
    ..moveTo(cx - w / 2 + 6, top)
    ..lineTo(cx - w / 2, top + 10)
    ..lineTo(cx - w / 2, bot)
    ..lineTo(cx + w / 2, bot)
    ..lineTo(cx + w / 2, top + 10)
    ..lineTo(cx + w / 2 - 6, top);

  Path _beakerPath(double cx, double top, double bot, double w) => Path()
    ..moveTo(cx - w / 2 - 3, top)
    ..lineTo(cx - w / 2, bot)
    ..lineTo(cx + w / 2, bot)
    ..lineTo(cx + w / 2 + 3, top);

  Path _flaskPath(double cx, double top, double bot, double w) => Path()
    ..moveTo(cx - 9, top)
    ..lineTo(cx - 9, top + 30)
    ..lineTo(cx - w / 2, bot)
    ..lineTo(cx + w / 2, bot)
    ..lineTo(cx + 9, top + 30)
    ..lineTo(cx + 9, top);

  /// 画一个容器场景：容器、液体、固体、气泡、火焰、烟、器械。
  void _vesselScene(
    Canvas canvas,
    BenchLook cur,
    BenchLook prev, {
    required bool main,
    bool small = false,
  }) {
    final kind = cur.s('v', 'none');
    final pose = cur.s('pose');
    final k = small ? 0.8 : 1.0;
    canvas.save();
    if (pose == 'lay' && !small && b.second != null) canvas.translate(48, 0);
    // 小容器整体缩放，底部贴桌面。
    canvas.translate(0, 146 * (1 - k));
    canvas.scale(k);
    double cx = 0;
    double top = 40, bot = 142, w = 44;
    Path path;
    switch (kind) {
      case 'bottle':
        top = 36;
        w = 60;
        path = _jarPath(cx, top, bot, w);
      case 'beaker':
        top = 50;
        w = 66;
        bot = 142;
        path = _beakerPath(cx, top, bot, w);
      case 'flask':
        top = 34;
        w = 76;
        path = _flaskPath(cx, top, bot, w);
      case 'plastic':
        top = 30;
        w = 54;
        path = _bottlePath(cx, top, bot, w, 10);
      case 'tube':
        top = 38;
        w = 34;
        path = _tubePath(cx, top, bot, w);
      default:
        path = Path();
    }
    final sq = cur.b('squash')
        ? (prev.b('squash') ? 1.0 : t)
        : (prev.b('squash') ? 1 - t : 0.0);
    canvas.save();
    if (kind == 'tube') {
      if (pose == 'lay') {
        canvas.translate(0, 80);
        canvas.rotate(1.5708 * 0.97);
        canvas.translate(0, -70);
      } else if (pose == 'tilt') {
        canvas.translate(0, 120);
        canvas.rotate(-0.7);
        canvas.translate(0, -120);
      } else if (pose == 'inv') {
        canvas.translate(0, 90);
        canvas.rotate(3.14159);
        canvas.translate(0, -90 - 4);
      }
    } else if (kind == 'beaker' && pose == 'inv') {
      canvas.translate(0, 98);
      canvas.rotate(3.14159);
      canvas.translate(0, -98);
    }
    if (kind == 'plastic' && sq > 0) {
      canvas.translate(0, 142);
      canvas.scale(1 - 0.3 * sq, 1 - 0.06 * sq);
      canvas.translate(0, -142);
    }
    if (kind != 'none') {
      final liqName = cur.s('liq');
      final prevLiq = prev.s('liq');
      final lv = _lerp(
        prev.s('liq').isEmpty ? cur.n('lv', 0.5) : prev.n('lv', 0.5),
        cur.n('lv', 0.5),
      );
      canvas.save();
      canvas.clipPath(
        path.shift(Offset.zero).transform(Matrix4.identity().storage),
      );
      final liquidTop =
          bot -
          (bot - top) *
              lv *
              (kind == 'bottle' || kind == 'plastic' ? 0.9 : 1.0);
      Color? col(String name) => _liq[name];
      if (liqName.isNotEmpty || prevLiq.isNotEmpty) {
        final cNew = col(liqName);
        final cOld = col(prevLiq);
        Color? c;
        if (cNew != null && cOld != null) {
          c = Color.lerp(cOld, cNew, t);
        } else {
          c = cNew ?? cOld;
        }
        final alpha = cNew == null ? 1 - t : (cOld == null ? t : 1);
        if (c != null) {
          final milky = liqName == 'milky' || prevLiq == 'milky';
          canvas.drawRect(
            Rect.fromLTRB(cx - 50, liquidTop, cx + 50, bot + 2),
            Paint()..color = c.withValues(alpha: (milky ? 0.95 : 0.85) * alpha),
          );
          if (liqName == 'redgrad') {
            canvas.drawRect(
              Rect.fromLTRB(
                cx - 50,
                liquidTop + (bot - liquidTop) * (1 - 0.7 * t),
                cx + 50,
                bot + 2,
              ),
              Paint()
                ..shader = const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xCCE05A5A), Color(0x00E05A5A)],
                ).createShader(Rect.fromLTRB(cx - 40, liquidTop, cx + 40, bot)),
            );
          }
          if (liqName == 'clear_top') {
            canvas.drawRect(
              Rect.fromLTRB(cx - 50, bot - 14, cx + 50, bot + 2),
              Paint()..color = const Color(0xFFA68A5E).withValues(alpha: t),
            );
          }
        }
        if (liqName == 'milky' && !prevLiq.contains('milky')) {
          // 浑浊：渐入的白色细点
          final dots = Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * t);
          for (var i = 0; i < 12; i++) {
            canvas.drawCircle(
              Offset(
                cx - 14 + (i * 7) % 28,
                liquidTop + 8 + (i * 11) % ((bot - liquidTop - 8).clamp(8, 90)),
              ),
              2.6,
              dots,
            );
          }
        }
      }
      // 固体
      final solName = cur.s('sol');
      final prevSol = prev.s('sol');
      for (final entry in [
        (solName, solName == prevSol ? 1.0 : t),
        (prevSol, solName == prevSol ? 0.0 : 1 - t),
      ]) {
        final name = entry.$1;
        final al = entry.$2;
        if (name.isEmpty || al <= 0) continue;
        final c = _sol[name] ?? _ink;
        final sp = cur.s('sp');
        Offset at = Offset(cx, bot - 8);
        if (sp == 'mouth') at = Offset(cx, top + 4);
        if (sp == 'mid') at = Offset(cx, (top + bot) / 2);
        if (name == 'ember') {
          at = Offset(cx, bot - 18);
          canvas.drawCircle(
            at,
            9,
            Paint()..color = const Color(0xFF2D3138).withValues(alpha: al),
          );
          canvas.drawCircle(
            at.translate(-2, -2),
            5,
            Paint()..color = c.withValues(alpha: al),
          );
        } else if (name == 'redspeck') {
          canvas.drawCircle(
            Offset(cx, bot - 5),
            3.5,
            Paint()..color = c.withValues(alpha: al),
          );
        } else {
          final p = Paint()..color = c.withValues(alpha: al);
          canvas.drawOval(
            Rect.fromCenter(center: at, width: 26, height: 12),
            p,
          );
          canvas.drawCircle(at.translate(-7, -6), 5, p);
          canvas.drawCircle(at.translate(6, -5), 4.5, p);
        }
      }
      canvas.restore();
      if (cur.b('wall') || prev.b('wall')) {
        for (var i = 0; i < 6; i++) {
          canvas.drawCircle(
            Offset(cx - 10 + (i % 2) * 20, 60 + i * 14),
            1.8,
            Paint()..color = const Color(0xFF8FC4DE).withValues(alpha: 0.9),
          );
        }
      }
      canvas.drawPath(path, _stroke);
      // 瓶口沿
      if (kind == 'bottle') {
        canvas.drawLine(
          Offset(cx - w / 2 - 4, top - 3),
          Offset(cx + w / 2 + 4, top - 3),
          _stroke..strokeWidth = 3,
        );
      } else if (kind == 'plastic') {
        canvas.drawRect(
          Rect.fromLTWH(cx - 12, top - 6, 24, 6),
          Paint()..color = const Color(0xFF5BA8D6),
        );
      } else if (kind == 'beaker') {
        canvas.drawLine(
          Offset(cx - w / 2 - 6, top),
          Offset(cx - w / 2 - 1, top - 2),
          _stroke,
        );
      }
      if (cur.b('rack')) {
        canvas.drawLine(
          Offset(cx - 30, bot + 2),
          Offset(cx + 30, bot + 2),
          _stroke..strokeWidth = 4,
        );
      }
    }
    canvas.restore();
    if (cur.s('lbl').isNotEmpty) _label(canvas, cur.s('lbl'), Offset(cx, 126));
    // 气泡
    final bubOn = _fade(prev.b('bub'), cur.b('bub'));
    if (bubOn > 0 && kind != 'none') {
      final bp = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: bubOn);
      final bs = Paint()
        ..color = _ink.withValues(alpha: bubOn)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final o in [
        Offset(cx - 8, 112),
        Offset(cx + 6, 96),
        Offset(cx - 2, 80),
        Offset(cx + 10, 118),
      ]) {
        canvas.drawCircle(o, 4, bp);
        canvas.drawCircle(o, 4, bs);
      }
    }
    // 不透明的器械与火焰
    _items(canvas, cur, prev, kind, cx, top);
    // 烟 / 雾
    final smoke = cur.s('smoke');
    if (smoke.isNotEmpty || prev.s('smoke').isNotEmpty) {
      final nm = smoke.isEmpty ? prev.s('smoke') : smoke;
      final al = smoke.isEmpty ? 1 - t : (prev.s('smoke').isEmpty ? t : 1);
      final c = nm == 'gas' ? const Color(0xFFE6D96A) : const Color(0xFFFFFFFF);
      final p = Paint()..color = c.withValues(alpha: 0.85 * al);
      for (final o in [
        Offset(cx - 10, 90),
        Offset(cx + 8, 76),
        Offset(cx - 2, 62),
        Offset(cx + 12, 100),
      ]) {
        canvas.drawCircle(o, 9, p);
        canvas.drawCircle(
          o,
          9,
          Paint()
            ..color = _ink.withValues(alpha: 0.35 * al)
            ..style = PaintingStyle.stroke,
        );
      }
    }
    final mist = _fade(prev.b('mist'), cur.b('mist'));
    if (mist > 0) {
      for (var i = 0; i < 9; i++) {
        canvas.drawCircle(
          Offset(cx - 22 + (i % 3) * 22, 58 + (i ~/ 3) * 8),
          2.4,
          Paint()..color = const Color(0xFF5BA8D6).withValues(alpha: mist),
        );
      }
    }
    canvas.restore();
  }

  void _items(
    Canvas canvas,
    BenchLook cur,
    BenchLook prev,
    String kind,
    double cx,
    double top,
  ) {
    final its = {...cur.list('it'), ...prev.list('it')};
    double alpha(String n) {
      final now = cur.list('it').contains(n);
      final was = prev.list('it').contains(n);
      return _fade(was, now);
    }

    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    if (its.contains('wire')) {
      final al = alpha('wire');
      canvas.drawPath(
        Path()
          ..moveTo(cx, 16)
          ..lineTo(cx, 60)
          ..lineTo(cx + 8, 76)
          ..lineTo(cx - 8, 92)
          ..lineTo(cx + 8, 108),
        line..color = const Color(0xFF3A3F45).withValues(alpha: al),
      );
      canvas.drawCircle(
        Offset(cx, 14),
        3,
        Paint()..color = const Color(0xFFE5482B).withValues(alpha: al),
      );
    }
    if (its.contains('spoon')) {
      final al = alpha('spoon');
      final y = kind == 'none' ? 88.0 : 58.0;
      canvas.drawLine(
        Offset(cx + 40, y - 30),
        Offset(cx, y),
        line..color = _ink.withValues(alpha: al),
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, y + 2), width: 16, height: 14),
        0,
        3.14159,
        true,
        Paint()..color = const Color(0xFFA0A8AE).withValues(alpha: al),
      );
      canvas.drawCircle(
        Offset(cx, y - 2),
        4,
        Paint()..color = const Color(0xFFF2E27A).withValues(alpha: al),
      );
    }
    if (its.contains('tongs')) {
      final al = alpha('tongs');
      canvas.drawPath(
        Path()
          ..moveTo(cx + 40, 36)
          ..lineTo(cx + 6, 78)
          ..moveTo(cx + 46, 42)
          ..lineTo(cx + 10, 82),
        line..color = _ink.withValues(alpha: al),
      );
    }
    if (its.contains('dropper')) {
      final al = alpha('dropper');
      canvas.drawLine(
        Offset(cx, 4),
        Offset(cx, 30),
        line
          ..strokeWidth = 5
          ..color = const Color(0xFFD94A4A).withValues(alpha: al),
      );
      canvas.drawLine(
        Offset(cx, 30),
        Offset(cx, 44),
        line
          ..strokeWidth = 3
          ..color = _ink.withValues(alpha: al),
      );
      canvas.drawCircle(
        Offset(cx, 52),
        2.4,
        Paint()..color = const Color(0xFFE05A5A).withValues(alpha: al),
      );
    }
    if (its.contains('brush')) {
      final al = alpha('brush');
      canvas.drawLine(
        Offset(cx + 2, 16),
        Offset(cx + 2, 100),
        line
          ..strokeWidth = 2
          ..color = _ink.withValues(alpha: al),
      );
      canvas.drawLine(
        Offset(cx + 2, 84),
        Offset(cx + 2, 112),
        line
          ..strokeWidth = 12
          ..color = const Color(0xFFB98B5A).withValues(alpha: al),
      );
    }
    if (its.contains('splint')) {
      final al = alpha('splint');
      canvas.drawLine(
        Offset(cx + 30, 12),
        Offset(cx + 6, 50),
        line
          ..strokeWidth = 3
          ..color = const Color(0xFFC79A5C).withValues(alpha: al),
      );
    }
    if (its.contains('jet')) {
      canvas.drawLine(
        const Offset(0, 142),
        const Offset(0, 118),
        line
          ..strokeWidth = 6
          ..color = _ink,
      );
      canvas.drawLine(
        const Offset(-10, 118),
        const Offset(10, 118),
        line..strokeWidth = 3,
      );
    }
    if (its.contains('lamp')) {
      final lit = cur.s('fl').isNotEmpty;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 80, 112, 34, 30),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFD8E6EE),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 80, 112, 34, 30),
          const Radius.circular(6),
        ),
        _stroke,
      );
      if (!lit && alpha('lamp') > 0) {
        canvas.drawLine(Offset(cx - 63, 108), Offset(cx - 63, 112), _stroke);
      }
    }
    if (its.contains('candle')) {
      final lit = _fade(prev.s('fl').isNotEmpty, cur.s('fl').isNotEmpty);
      _candle(canvas, cx, 142, 1, litAmt: lit);
    }
    // 火焰
    final f = cur.s('fl');
    final pf = prev.s('fl');
    if (f.isNotEmpty || pf.isNotEmpty) {
      final nm = f.isEmpty ? pf : f;
      final fp = f.isEmpty ? prev.s('fp') : cur.s('fp');
      final al = f.isEmpty ? 1 - t : 1.0;
      final grow = pf.isEmpty ? t : 1.0;
      Color c = _flame[nm] ?? _flame['orange']!;
      if (pf.isNotEmpty && f.isNotEmpty && pf != f) {
        c = Color.lerp(_flame[pf], _flame[f], t) ?? c;
      }
      Offset at;
      switch (fp) {
        case 'spoon':
          at = Offset(cx, kind == 'none' ? 78 : 48);
        case 'wick':
          at = Offset(cx, 112);
        case 'jet':
          at = const Offset(0, 110);
        case 'mouth':
          at = Offset(
            cx,
            kind == 'tube' && cur.s('pose') == 'inv' ? 130 : top - 6,
          );
        case 'lamp':
          at = Offset(cx - 63, 104);
        default:
          at = Offset(cx, top - 6);
      }
      _flameShape(canvas, at, c, al, grow);
    }
    // 光、火星
    final gl = _fade(prev.b('glow'), cur.b('glow'));
    if (gl > 0) {
      final p = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: 0.95 * gl),
            const Color(0x00FFF2B0),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, 100), radius: 44));
      canvas.drawCircle(Offset(cx, 100), 44, p);
    }
    final sp = _fade(prev.b('sparks'), cur.b('sparks'));
    if (sp > 0) {
      final p = Paint()..color = const Color(0xFFFFB300).withValues(alpha: sp);
      for (final o in [
        Offset(cx - 24, 70),
        Offset(cx + 22, 82),
        Offset(cx - 18, 104),
        Offset(cx + 26, 112),
        Offset(cx, 66),
        Offset(cx + 10, 96),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - 6)
            ..lineTo(o.dx + 2, o.dy - 2)
            ..lineTo(o.dx + 6, o.dy)
            ..lineTo(o.dx + 2, o.dy + 2)
            ..lineTo(o.dx, o.dy + 6)
            ..lineTo(o.dx - 2, o.dy + 2)
            ..lineTo(o.dx - 6, o.dy)
            ..lineTo(o.dx - 2, o.dy - 2)
            ..close(),
          p,
        );
      }
    }
    // 温度计
    if (cur.m['thermo'] != null) {
      final th = _lerp(
        prev.m['thermo'] is num ? prev.n('thermo') : cur.n('thermo'),
        cur.n('thermo'),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 14, 30, 8, 100),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 14, 30, 8, 100),
          const Radius.circular(4),
        ),
        _stroke,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx + 16.5, 124 - 80 * th, 3, 6 + 80 * th),
        Paint()..color = const Color(0xFFE53935),
      );
    }
  }

  void _flameShape(
    Canvas canvas,
    Offset at,
    Color c,
    double alpha,
    double grow,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(grow.clamp(0.1, 1.0));
    final p = Path()
      ..moveTo(0, -30)
      ..cubicTo(14, -12, 14, 0, 0, 6)
      ..cubicTo(-14, 0, -14, -12, 0, -30)
      ..close();
    canvas.drawPath(p, Paint()..color = c.withValues(alpha: 0.9 * alpha));
    canvas.drawPath(
      Path()
        ..moveTo(0, -14)
        ..cubicTo(6, -6, 6, 0, 0, 3)
        ..cubicTo(-6, 0, -6, -6, 0, -14)
        ..close(),
      Paint()..color = const Color(0xFFFFF8D0).withValues(alpha: 0.9 * alpha),
    );
    canvas.restore();
  }

  void _candle(
    Canvas canvas,
    double cx,
    double base,
    double alpha, {
    double litAmt = 1,
    bool smoke = false,
    double h = 36,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 7, base - h, 14, h),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF7F0DC).withValues(alpha: alpha),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 7, base - h, 14, h),
        const Radius.circular(2),
      ),
      _stroke..strokeWidth = 1.6,
    );
    canvas.drawLine(
      Offset(cx, base - h),
      Offset(cx, base - h - 5),
      _stroke..strokeWidth = 1.6,
    );
    if (litAmt > 0) {
      _flameShape(
        canvas,
        Offset(cx, base - h - 4),
        _flame['orange']!,
        litAmt,
        litAmt,
      );
    }
    if (smoke) {
      canvas.drawPath(
        Path()
          ..moveTo(cx, base - h - 6)
          ..cubicTo(
            cx - 8,
            base - h - 16,
            cx + 8,
            base - h - 22,
            cx,
            base - h - 32,
          ),
        Paint()
          ..color = const Color(0xFF9AA5AE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  /// 烧杯里两支高低不同的蜡烛，下层二氧化碳逐渐倒满。
  void _candles(Canvas canvas) {
    const cx = 120.0;
    final path = _beakerPath(cx, 30, 142, 120);
    final gf = b.n('gasfill');
    final pgf = a.m['gasfill'] is num ? a.n('gasfill') : 0.0;
    final g = _lerp(pgf, gf);
    if (g > 0) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTRB(40, 142 - 112 * g, 200, 144),
        Paint()..color = const Color(0xFFC9D8E6).withValues(alpha: 0.75),
      );
      canvas.restore();
    }
    canvas.drawPath(path, _stroke);
    final now = b.nums('candles');
    final was = a.nums('candles');
    for (var i = 0; i < 2; i++) {
      final n1 = now.length > i && now[i] > 0;
      final w1 = was.length > i ? was[i] > 0 : n1;
      final lit = _fade(w1, n1);
      final x = i == 0 ? 90.0 : 150.0;
      canvas.save();
      _candle(
        canvas,
        x,
        142,
        1,
        litAmt: lit,
        h: i == 0 ? 30 : 60,
        smoke: !n1 && !w1 ? false : (!n1 && t > 0.3),
      );
      canvas.restore();
    }
    if (pgf == 0 && gf > 0) {
      // 倒气体的杯口示意
      canvas.drawLine(
        const Offset(214, 20),
        const Offset(176, 36),
        _stroke
          ..strokeWidth = 5
          ..color = const Color(0xFFB7C4D0),
      );
    }
  }

  void _electro(Canvas canvas) {
    final g = b.nums('g');
    final pg = a.nums('g');
    // 水槽
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 118, 160, 26),
        const Radius.circular(6),
      ),
      Paint()..color = _liq['water']!.withValues(alpha: 0.9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 118, 160, 26),
        const Radius.circular(6),
      ),
      _stroke,
    );
    for (var i = 0; i < 2; i++) {
      final cx = i == 0 ? 90.0 : 150.0;
      final gv = g.length > i ? g[i] : 0.0;
      final pv = pg.length > i ? pg[i] : gv;
      final lvl = _lerp(pv, gv);
      final tube = Rect.fromLTRB(cx - 18, 14, cx + 18, 128);
      canvas.drawRect(
        tube,
        Paint()..color = _liq['water']!.withValues(alpha: 0.85),
      );
      canvas.drawRect(
        Rect.fromLTRB(cx - 18, 14, cx + 18, 14 + 100 * lvl),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.drawRect(tube, _stroke);
      canvas.drawLine(
        Offset(cx, 128),
        Offset(cx, 142),
        _stroke..strokeWidth = 4,
      );
      if (b.b('bub')) {
        for (final o in [
          Offset(cx - 5, 120),
          Offset(cx + 5, 108),
          Offset(cx, 96),
        ]) {
          canvas.drawCircle(o, 3, Paint()..color = const Color(0xFFFFFFFF));
          canvas.drawCircle(o, 3, _stroke..strokeWidth = 1.2);
        }
      }
    }
    _label(canvas, '负极', const Offset(90, 4));
    _label(canvas, '正极', const Offset(150, 4));
  }

  void _plate(Canvas canvas) {
    // 烧杯里是热水，水里有一块白磷；铜片上放白磷和红磷。
    final path = _beakerPath(120, 70, 142, 150);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      const Rect.fromLTRB(40, 94, 200, 144),
      Paint()..color = const Color(0xFFE8B7A0).withValues(alpha: 0.85),
    );
    canvas.restore();
    canvas.drawPath(path, _stroke);
    canvas.drawCircle(
      const Offset(120, 130),
      6,
      Paint()..color = const Color(0xFFF6F1D0),
    );
    canvas.drawCircle(const Offset(120, 130), 6, _stroke..strokeWidth = 1.4);
    canvas.drawRect(
      const Rect.fromLTWH(60, 66, 120, 5),
      Paint()..color = _sol['copper']!,
    );
    canvas.drawCircle(
      const Offset(88, 60),
      6,
      Paint()..color = const Color(0xFFF6F1D0),
    );
    canvas.drawCircle(const Offset(152, 60), 6, Paint()..color = _sol['redp']!);
    _label(canvas, '白磷', const Offset(88, 38));
    _label(canvas, '红磷', const Offset(152, 38));
    if (b.s('fl').isNotEmpty) {
      _flameShape(
        canvas,
        const Offset(88, 54),
        _flame['orange']!,
        1,
        t < 1 && a.s('fl').isEmpty ? t : 1,
      );
    }
  }

  void _balance(Canvas canvas) {
    const cx = 120.0;
    final tiltTo = b.s('bal') == 'heavier' ? 0.12 : 0.0;
    final tiltFrom = a.s('bal') == 'heavier' ? 0.12 : 0.0;
    final tilt = _lerp(tiltFrom, tiltTo);
    canvas.drawLine(
      const Offset(cx, 138),
      const Offset(cx, 56),
      _stroke..strokeWidth = 4,
    );
    canvas.drawLine(
      const Offset(cx - 22, 142),
      const Offset(cx + 22, 142),
      _stroke..strokeWidth = 4,
    );
    canvas.save();
    canvas.translate(cx, 56);
    canvas.rotate(tilt);
    canvas.drawLine(
      const Offset(-80, 0),
      const Offset(80, 0),
      _stroke..strokeWidth = 3,
    );
    // 左盘（放实验物）、右盘（砝码）
    final panL = Offset(-80, 40 + 80 * -0.0);
    canvas.drawLine(const Offset(-80, 0), panL, _stroke..strokeWidth = 1.4);
    canvas.drawLine(
      const Offset(80, 0),
      const Offset(80, 40),
      _stroke..strokeWidth = 1.4,
    );
    canvas.drawLine(
      const Offset(-98, 40),
      const Offset(-62, 40),
      _stroke..strokeWidth = 4,
    );
    canvas.drawLine(
      const Offset(62, 40),
      const Offset(98, 40),
      _stroke..strokeWidth = 4,
    );
    canvas.drawRect(
      const Rect.fromLTWH(74, 30, 12, 10),
      Paint()..color = const Color(0xFFB0B7BD),
    );
    // 左盘物品（随天平一起倾斜）
    canvas.save();
    canvas.translate(-80, 40);
    final v = b.s('v', 'none');
    if (v == 'flask') {
      canvas.scale(0.55);
      canvas.translate(0, -142);
      _vesselScene(canvas, b, a, main: true);
    } else {
      final its = b.list('it');
      if (its.contains('mg') || its.contains('tongs')) {
        canvas.drawLine(
          const Offset(-14, -4),
          const Offset(14, -4),
          Paint()
            ..color = const Color(0xFFB8BEC4)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      }
      if (b.s('sol') == 'white' || b.s('sol') == 'whitepan') {
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -6), width: 28, height: 12),
          Paint()..color = const Color(0xFFF7F7F2),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -6), width: 28, height: 12),
          _stroke..strokeWidth = 1.2,
        );
      }
      if (b.b('glow')) {
        canvas.drawCircle(
          const Offset(0, -10),
          26 * t,
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9),
        );
      }
    }
    canvas.restore();
    canvas.restore();
    // 指针与平衡标记
    canvas.drawLine(
      const Offset(cx, 40),
      const Offset(cx, 56),
      _stroke..strokeWidth = 2.4,
    );
    _label(canvas, tiltTo == 0 ? '平衡' : '左边更重', const Offset(cx, 8));
  }

  void _link(Canvas canvas, BenchLook sec) {
    // 导管：从左边容器口通到右边容器里。
    final on = b.b('link');
    final p = Paint()
      ..color = _ink.withValues(alpha: on ? 1 : 0.0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    if (!on) return;
    final lay = b.s('pose') == 'lay';
    canvas.drawPath(
      lay
          ? (Path()
              ..moveTo(144, 78)
              ..lineTo(178, 58)
              ..lineTo(178, 96))
          : (Path()
              ..moveTo(62, 22)
              ..lineTo(62, 14)
              ..lineTo(178, 14)
              ..lineTo(178, 92)),
      p,
    );
  }

  void _label(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: _ink,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at.translate(-tp.width / 2, 0));
  }

  @override
  bool shouldRepaint(BenchPainter old) =>
      old.t != t || old.b != b || old.a != a;
}
