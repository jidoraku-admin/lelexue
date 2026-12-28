import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import 'recipe_co2_bench.dart';
import 'recipe_gas_bench.dart';
import 'recipe_burn_bench.dart';
import 'recipe_candle_bench.dart';
import 'recipe_litmus_bench.dart';
import 'recipe_cuo_bench.dart';
import 'recipe_mass_bench.dart';
import 'recipe_methane_bench.dart';
import 'recipe_water_bench.dart';
import 'recipe_diffuse_bench.dart';
import 'recipe_air_bench.dart';
import 'recipe_iron_bench.dart';

/// 「闯·实验配方」的实验台画面：状态是一组字符串键值（见 recipes.json 的 benchInit 与 ops.effect），
/// 每次操作成功后换状态，台面跟着变（试管位置、液体、酒精灯、火焰、冰块、蜡烛、烧杯、铁钉……）。
/// 只用 CustomPaint 画，没有循环动画；颜色只用柔和色，不出吓人画面（0043）。
const Size recipeBenchSize = Size(320, 190);

const _ink = Color(0xFF5B6770);
const _glass = Color(0xFFBFE3F2);

/// 试管口朝向（单位向量，画面坐标 y 向下）；vert＝竖直口朝上（放在架上或刚夹起）。
Offset _poseDir(String pose) => switch (pose) {
  'up' => const Offset(-0.7, -0.7),
  'mate' => const Offset(-0.9, 0.45),
  'self' => const Offset(0.9, 0.45),
  'down' => const Offset(-0.3, 0.95),
  _ => const Offset(0, -1),
};

const _tubeLen = 80.0;
const _heldBottom = Offset(212, 104);
const _rackBottom = Offset(58, 168);

/// 试管当前的底端与口端（台面坐标）。
(Offset, Offset) tubeEnds(Map<String, String> st) {
  final held = st['tubeAt'] == 'held';
  final b = held ? _heldBottom : _rackBottom;
  final d = held ? _poseDir(st['pose'] ?? 'vert') : const Offset(0, -1);
  return (b, b + d * _tubeLen);
}

/// 各位置在台面上的热区（随试管位置变化）。
Rect recipeZoneRect(String id, Map<String, String> st) {
  final burn = burnZoneRect(id);
  if (burn != null) return burn;
  final candle = candleZoneRect(id);
  if (candle != null) return candle;
  final litmus = litmusZoneRect(id);
  if (litmus != null) return litmus;
  final cuo = cuoZoneRect(id);
  if (cuo != null) return cuo;
  final mass = massZoneRect(id);
  if (mass != null) return mass;
  final methane = methaneZoneRect(id);
  if (methane != null) return methane;
  final air = airZoneRect(id);
  if (air != null) return air;
  final iron = ironZoneRect(id);
  if (iron != null) return iron;
  final diffuse = diffuseZoneRect(id);
  if (diffuse != null) return diffuse;
  final water = waterZoneRect(id);
  if (water != null) return water;
  final co2 = co2ZoneRect(id);
  if (co2 != null) return co2;
  final gas = gasZoneRect(id);
  if (gas != null) return gas;
  switch (id) {
    case 'tube':
      final (b, m) = tubeEnds(st);
      return Rect.fromPoints(b, m).inflate(16);
    case 'rack':
      return const Rect.fromLTWH(14, 96, 90, 86);
    case 'lamp':
      return const Rect.fromLTWH(186, 118, 76, 66);
    case 'flame':
      return const Rect.fromLTWH(176, 56, 96, 62);
    case 'beaker':
      return const Rect.fromLTWH(22, 96, 96, 86);
    case 'candle':
      return const Rect.fromLTWH(132, 84, 90, 98);
    case 'damp':
      return const Rect.fromLTWH(230, 96, 82, 86);
    case 'verdict':
      return const Rect.fromLTWH(70, 4, 180, 52);
  }
  return Rect.zero;
}

/// 做错时台面上的「出事」标记：在出事的位置画一个醒目的爆裂星和一句短字（不吓人，不闪烁）。
class RecipeMishap {
  const RecipeMishap({required this.text, required this.at});
  final String text;
  final Rect at;
}

class RecipeBench extends StatelessWidget {
  const RecipeBench({
    super.key,
    required this.scene,
    required this.state,
    this.mishap,
  });
  final String scene;
  final Map<String, String> state;
  final RecipeMishap? mishap;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: recipeBenchSize.width / recipeBenchSize.height,
    child: CustomPaint(painter: RecipeBenchPainter(scene, state, mishap)),
  );
}

class RecipeBenchPainter extends CustomPainter {
  RecipeBenchPainter(this.scene, this.st, [this.mishap]);
  final String scene;
  final Map<String, String> st;
  final RecipeMishap? mishap;

  String _s(String k, [String d = '']) => st[k] ?? d;

  Paint get _line => Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / recipeBenchSize.width,
      size.height / recipeBenchSize.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & recipeBenchSize,
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFF6F9FB),
    );
    // 桌面
    canvas.drawRect(
      const Rect.fromLTWH(0, 176, 320, 14),
      Paint()..color = const Color(0xFFE9DFC9),
    );
    if (scene == 'water') {
      paintWaterScene(canvas, st);
    } else if (scene == 'burn') {
      paintBurnScene(canvas, st);
    } else if (scene == 'candle') {
      paintCandleScene(canvas, st);
    } else if (scene == 'litmus') {
      paintLitmusScene(canvas, st);
    } else if (scene == 'cuo') {
      paintCuoScene(canvas, st);
    } else if (scene == 'mass') {
      paintMassScene(canvas, st);
    } else if (scene == 'methane') {
      paintMethaneScene(canvas, st);
    } else if (scene == 'air') {
      paintAirScene(canvas, st);
    } else if (scene == 'iron') {
      paintIronScene(canvas, st);
    } else if (scene == 'diffuse') {
      paintDiffuseScene(canvas, st);
    } else if (scene == 'co2') {
      paintCo2Scene(canvas, st);
    } else if (scene == 'gas') {
      paintGasScene(canvas, st);
    } else if (scene == 'heat') {
      _heatScene(canvas);
    } else {
      _changeScene(canvas);
    }
    final m = mishap;
    if (m != null) _paintMishap(canvas, m);
    canvas.restore();
  }

  void _paintMishap(Canvas canvas, RecipeMishap m) {
    // 台面外框变红，出事的位置画一颗爆裂星，旁边写一句短字。
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & recipeBenchSize,
        const Radius.circular(10),
      ).deflate(1.5),
      Paint()
        ..color = const Color(0x99E57373)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final c = m.at.center;
    final star = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? 22.0 : 11.0;
      final a = i * math.pi / 8;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xDDFFC857));
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0xFFE57373)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: '!',
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: Color(0xFFB71C1C),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    final label = TextPainter(
      text: TextSpan(
        text: m.text,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: Color(0xFFB71C1C),
          fontSize: 13,
          fontWeight: FontWeight.bold,
          backgroundColor: Color(0xE6FFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = (c.dx - label.width / 2).clamp(
      4.0,
      recipeBenchSize.width - label.width - 4,
    );
    final y = (c.dy - 40).clamp(4.0, recipeBenchSize.height - label.height - 4);
    label.paint(canvas, Offset(x, y));
  }

  // ───────────── 加热试管 ─────────────
  void _heatScene(Canvas canvas) {
    _person(canvas, const Offset(30, 150), '同伴');
    _rack(canvas);
    _lamp(canvas);
    _tube(canvas);
  }

  void _person(Canvas canvas, Offset c, String label) {
    final p = Paint()..color = const Color(0xFFB9C4CC);
    canvas.drawCircle(c + const Offset(0, -24), 9, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + const Offset(0, 0), width: 20, height: 28),
        const Radius.circular(6),
      ),
      p,
    );
    _text(canvas, label, c + const Offset(-14, 16), 10);
  }

  void _rack(Canvas canvas) {
    final p = Paint()..color = const Color(0xFFC9A66B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 162, 56, 8),
        const Radius.circular(3),
      ),
      p,
    );
    canvas.drawRect(const Rect.fromLTWH(34, 170, 6, 8), p);
    canvas.drawRect(const Rect.fromLTWH(76, 170, 6, 8), p);
  }

  void _lamp(Canvas canvas) {
    final lamp = _s('lamp', 'capped');
    const cx = 224.0;
    // 灯身
    final body = Path()
      ..moveTo(cx - 26, 172)
      ..quadraticBezierTo(cx - 30, 150, cx - 12, 142)
      ..lineTo(cx + 12, 142)
      ..quadraticBezierTo(cx + 30, 150, cx + 26, 172)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFD6ECE4));
    canvas.drawPath(body, _line);
    // 酒精液面
    canvas.drawRect(
      const Rect.fromLTWH(cx - 22, 158, 44, 12),
      Paint()..color = const Color(0x55A5D8F0),
    );
    // 灯芯
    canvas.drawRect(
      const Rect.fromLTWH(cx - 3, 128, 6, 14),
      Paint()..color = const Color(0xFF8A7B66),
    );
    if (lamp == 'capped' || lamp == 'out') {
      // 灯帽罩住灯芯
      final cap = RRect.fromRectAndRadius(
        const Rect.fromLTWH(cx - 12, 120, 24, 24),
        const Radius.circular(8),
      );
      canvas.drawRRect(cap, Paint()..color = const Color(0xFFB8DCD0));
      canvas.drawRRect(cap, _line);
    } else if (lamp == 'open') {
      // 灯帽放在一旁
      final cap = RRect.fromRectAndRadius(
        const Rect.fromLTWH(262, 160, 22, 16),
        const Radius.circular(6),
      );
      canvas.drawRRect(cap, Paint()..color = const Color(0xFFB8DCD0));
      canvas.drawRRect(cap, _line);
    }
    if (lamp == 'lit') {
      final outer = Path()
        ..moveTo(cx, 128)
        ..cubicTo(cx - 22, 112, cx - 14, 88, cx, 76)
        ..cubicTo(cx + 14, 88, cx + 22, 112, cx, 128)
        ..close();
      canvas.drawPath(outer, Paint()..color = const Color(0xCCF6A03C));
      final inner = Path()
        ..moveTo(cx, 126)
        ..cubicTo(cx - 9, 116, cx - 6, 104, cx, 98)
        ..cubicTo(cx + 6, 104, cx + 9, 116, cx, 126)
        ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFFFFF2B0));
      _text(canvas, '外焰', const Offset(cx + 20, 92), 10);
    }
    if (lamp == 'out') {
      _text(canvas, '已灭', const Offset(cx - 12, 108), 10);
    }
  }

  void _tube(Canvas canvas) {
    final (b, m) = tubeEnds(st);
    final d = (m - b) / _tubeLen;
    final ang = math.atan2(d.dx, -d.dy);
    canvas.save();
    canvas.translate(b.dx, b.dy);
    canvas.rotate(ang);
    // 此坐标系里：底在原点，口朝 -y。
    const w = 14.0;
    final tube = Path()
      ..moveTo(-w / 2, -_tubeLen)
      ..lineTo(-w / 2, -w / 2)
      ..arcToPoint(
        const Offset(w / 2, -w / 2),
        radius: const Radius.circular(w / 2),
        clockwise: false,
      )
      ..lineTo(w / 2, -_tubeLen);
    final liquid = _s('liquid', 'none');
    if (liquid == 'third') {
      final heat = _s('heat', 'none');
      final warm = heat == 'pre' || heat == 'focus';
      final fill = Path()
        ..moveTo(-w / 2, -_tubeLen / 3)
        ..lineTo(-w / 2, -w / 2)
        ..arcToPoint(
          const Offset(w / 2, -w / 2),
          radius: const Radius.circular(w / 2),
          clockwise: false,
        )
        ..lineTo(w / 2, -_tubeLen / 3)
        ..close();
      canvas.drawPath(
        fill,
        Paint()..color = warm ? const Color(0xFFF2D6A8) : _glass,
      );
      if (heat == 'focus') {
        for (final o in const [
          Offset(-2, -10),
          Offset(3, -18),
          Offset(-3, -24),
        ]) {
          canvas.drawCircle(o, 1.8, Paint()..color = Colors.white);
        }
      }
    }
    canvas.drawPath(tube, _line);
    // 口沿
    canvas.drawLine(
      const Offset(-w / 2 - 2, -_tubeLen),
      const Offset(w / 2 + 2, -_tubeLen),
      _line,
    );
    if (_s('clamp') == '1') {
      // 试管夹：夹在离口约 1/3 处
      final y = -_tubeLen * 0.72;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-w / 2 - 3, y - 5, w / 2 + 3, y + 5),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF9C6B3F),
      );
      canvas.drawLine(
        Offset(w / 2 + 3, y),
        Offset(w / 2 + 26, y - 4),
        Paint()
          ..color = const Color(0xFF9C6B3F)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
    if (_s('checked') == '1') {
      // 检查通过的小对勾，贴在试管旁
      final c = b + (m - b) * 0.5 + const Offset(24, 0);
      canvas.drawCircle(c, 9, Paint()..color = const Color(0xFF6CC38A));
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - 4, c.dy)
          ..lineTo(c.dx - 1, c.dy + 3)
          ..lineTo(c.dx + 5, c.dy - 4),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    final heat = _s('heat', 'none');
    if (heat == 'pre') {
      _text(canvas, '↔ 来回移动', b + const Offset(24, -4), 10);
    } else if (heat == 'focus') {
      _text(canvas, '集中加热', b + const Offset(24, -4), 10);
    } else if (heat == 'cooled') {
      _text(canvas, '自然冷却', const Offset(24, 120), 10);
    }
    if (_s('tubeAt') == 'held' && _s('pose') == 'up') {
      _text(canvas, '口朝无人处', m + const Offset(-24, -14), 10);
    }
  }

  // ───────────── 辨别变化 ─────────────
  void _changeScene(Canvas canvas) {
    _verdictBoard(canvas);
    // 烧杯（左）
    _beaker(canvas, const Offset(70, 176), 44, 52);
    final ice = _s('ice', 'table');
    if (ice == 'table') {
      _ice(canvas, const Offset(40, 160));
    } else if (ice == 'melted') {
      // 烧杯里是水，没有冰了
      canvas.drawRect(
        const Rect.fromLTWH(50, 152, 40, 22),
        Paint()..color = _glass,
      );
      _text(canvas, '还是水', const Offset(50, 140), 10);
    }
    // 蜡烛（中）
    _candle(canvas, const Offset(170, 176));
    // 铁钉（右）
    _nail(canvas, const Offset(262, 176));
  }

  void _verdictBoard(Canvas canvas) {
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(70, 6, 180, 40),
      const Radius.circular(8),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFF8E6));
    canvas.drawRRect(r, _line..strokeWidth = 1.6);
    final stamps = [
      for (final k in const ['v1', 'v2', 'v3'])
        if (_s(k).isNotEmpty) _s(k),
    ];
    if (stamps.isEmpty) {
      _text(canvas, '判定牌：把结论放这里', const Offset(88, 20), 12);
    } else {
      for (var i = 0; i < stamps.length; i++) {
        _text(canvas, '✓ ${stamps[i]}', Offset(86, 10.0 + i * 11.5), 10);
      }
    }
  }

  void _beaker(Canvas canvas, Offset bottomCenter, double w, double h) {
    final x = bottomCenter.dx;
    final y = bottomCenter.dy;
    final path = Path()
      ..moveTo(x - w / 2 - 3, y - h)
      ..lineTo(x - w / 2, y)
      ..lineTo(x + w / 2, y)
      ..lineTo(x + w / 2 + 3, y - h);
    canvas.drawPath(path, _line);
  }

  void _ice(Canvas canvas, Offset c) {
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: 22, height: 20),
      const Radius.circular(4),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0xFFDDF1FA));
    canvas.drawRRect(r, _line..strokeWidth = 1.6);
    _text(canvas, '冰块', c + const Offset(-10, 14), 10);
  }

  void _candle(Canvas canvas, Offset base) {
    final lit = _s('candle', 'unlit') == 'lit';
    final fog = _s('cover') == 'fog';
    final top = lit ? 128.0 : 122.0;
    final body = Rect.fromLTRB(base.dx - 7, top, base.dx + 7, base.dy);
    canvas.drawRect(body, Paint()..color = const Color(0xFFFFF4D6));
    canvas.drawRect(body, _line..strokeWidth = 1.8);
    canvas.drawLine(
      Offset(base.dx, top),
      Offset(base.dx, top - 5),
      Paint()
        ..color = _ink
        ..strokeWidth = 1.6,
    );
    if (lit) {
      final f = Path()
        ..moveTo(base.dx, top - 5)
        ..cubicTo(
          base.dx - 10,
          top - 14,
          base.dx - 6,
          top - 26,
          base.dx,
          top - 32,
        )
        ..cubicTo(
          base.dx + 6,
          top - 26,
          base.dx + 10,
          top - 14,
          base.dx,
          top - 5,
        )
        ..close();
      canvas.drawPath(f, Paint()..color = const Color(0xCCF6A03C));
    }
    if (fog) {
      // 罩在上面的干冷烧杯：杯壁出现水珠
      final cover = RRect.fromRectAndRadius(
        Rect.fromLTRB(base.dx - 26, 84, base.dx + 26, base.dy - 2),
        const Radius.circular(6),
      );
      canvas.drawRRect(cover, Paint()..color = const Color(0x22A5C8E0));
      canvas.drawRRect(cover, _line..strokeWidth = 1.6);
      for (final o in const [
        Offset(-18, 96),
        Offset(-8, 104),
        Offset(12, 92),
        Offset(20, 108),
        Offset(0, 98),
      ]) {
        canvas.drawCircle(
          Offset(base.dx + o.dx, o.dy),
          2,
          Paint()..color = const Color(0xFF8FC8E6),
        );
      }
      _text(canvas, '杯壁有水珠', Offset(base.dx - 26, 72), 10);
    }
  }

  void _nail(Canvas canvas, Offset base) {
    final rust = _s('nail', 'plain') == 'rust';
    final tray = RRect.fromRectAndRadius(
      Rect.fromLTWH(base.dx - 34, base.dy - 14, 68, 14),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      tray,
      Paint()..color = rust ? const Color(0xFFCFE7EF) : const Color(0xFFEEF0F2),
    );
    canvas.drawRRect(tray, _line..strokeWidth = 1.6);
    final nail = Paint()
      ..color = rust ? const Color(0xFFB4673A) : const Color(0xFF9AA0A6)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(base.dx - 18, base.dy - 20),
      Offset(base.dx + 14, base.dy - 20),
      nail,
    );
    canvas.drawLine(
      Offset(base.dx - 20, base.dy - 26),
      Offset(base.dx - 20, base.dy - 14),
      nail,
    );
    _text(
      canvas,
      rust ? '铁钉：有了红褐色的锈' : '铁钉',
      Offset(base.dx - 34, base.dy - 46),
      10,
    );
  }

  void _text(Canvas canvas, String s, Offset at, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          color: _ink,
          fontSize: size,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(RecipeBenchPainter old) =>
      old.scene != scene ||
      old.mishap?.text != mishap?.text ||
      old.mishap?.at != mishap?.at ||
      !_same(old.st, st);

  static bool _same(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }
}
