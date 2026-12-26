import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../../content/particle_bench_model.dart';

/// 粒子台面：按粒子的原子组成（元素符号 → 个数）把每个粒子画出来，数量与 [state] 一致。
/// 原子种类和个数只来自数据里的 atoms，与化学式对应；没有 atoms 的粒子不画。
class ParticleTable extends StatelessWidget {
  const ParticleTable({
    super.key,
    required this.particles,
    required this.state,
  });

  final List<ParticleKind> particles;
  final BenchState state;

  /// 给读屏和测试用：台面上每种粒子的个数。
  String get summary => [
    for (final p in particles)
      if (p.atoms.isNotEmpty) '${p.label} ${state[p.id] ?? 0} 个',
  ].join('，');

  @override
  Widget build(BuildContext context) {
    final drawn = [
      for (final p in particles)
        if (p.atoms.isNotEmpty) p,
    ];
    if (drawn.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: '台面：$summary',
      container: true,
      child: ExcludeSemantics(
        child: Container(
          key: const Key('particle-table'),
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F7FF),
            border: Border.all(color: const Color(0xFFB7CBE6)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in drawn)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(
                          _shortName(p),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Expanded(
                        child: (state[p.id] ?? 0) == 0
                            ? const Text(
                                '—',
                                style: TextStyle(color: Color(0xFF8A99AD)),
                              )
                            : Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (var i = 0; i < (state[p.id] ?? 0); i++)
                                    CustomPaint(
                                      key: Key('particle-draw-${p.id}-$i'),
                                      size: moleculeSize(p.atoms),
                                      painter: MoleculePainter(
                                        p.atoms,
                                        DefaultTextStyle.of(context).style,
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _shortName(ParticleKind p) {
    final i = p.label.indexOf(' ');
    final name = i > 0 ? p.label.substring(i + 1) : p.label;
    final j = name.indexOf('（');
    return j > 0 ? name.substring(0, j) : name;
  }
}

const double _r = 12;

/// 一个粒子所占的画布大小。
Size moleculeSize(Map<String, int> atoms) {
  final pos = _layout(atoms);
  var maxX = 0.0, maxY = 0.0;
  for (final p in pos) {
    maxX = math.max(maxX, p.at.dx + _r);
    maxY = math.max(maxY, p.at.dy + _r);
  }
  return Size(maxX + 2, maxY + 2);
}

/// 各原子的圆心（以左上角为原点，已平移到非负）。
/// 中心原子：个数最少的非氢元素；两边的原子对称放置。水为弯折，二氧化碳等为直线。
List<_AtomAt> _layout(Map<String, int> atoms) {
  final list = <String>[
    for (final e in atoms.entries)
      for (var i = 0; i < e.value; i++) e.key,
  ];
  if (list.length == 1) return [_AtomAt(list[0], const Offset(_r + 1, _r + 1))];
  final kinds = atoms.keys.toList();
  if (kinds.length == 1) {
    // 同种原子相连：H₂、O₂ 横排紧靠。
    return [
      for (var i = 0; i < list.length; i++)
        _AtomAt(list[i], Offset(_r + 1 + i * (_r * 1.7), _r + 1)),
    ];
  }
  final centerEl =
      (kinds.where((k) => k != 'H').toList()
            ..sort((a, b) => atoms[a]!.compareTo(atoms[b]!)))
          .first;
  final side = [
    for (final e in list)
      if (e != centerEl) e,
  ];
  final n = side.length;
  final res = <_AtomAt>[];
  final bent = centerEl == 'O' && n == 2 && side.every((e) => e == 'H');
  if (bent) {
    const a = 52 * math.pi / 180; // 水分子键角约 104.5°
    final cx = _r + 1 + _r * 2.05 * math.sin(a);
    final cy = _r + 1;
    res.add(_AtomAt(centerEl, Offset(cx, cy)));
    res.add(
      _AtomAt(
        'H',
        Offset(cx - _r * 2.05 * math.sin(a), cy + _r * 2.05 * math.cos(a)),
      ),
    );
    res.add(
      _AtomAt(
        'H',
        Offset(cx + _r * 2.05 * math.sin(a), cy + _r * 2.05 * math.cos(a)),
      ),
    );
    return res;
  }
  // 直线：side 一半在左、中心、另一半在右。
  final left = side.sublist(0, n ~/ 2), right = side.sublist(n ~/ 2);
  var x = _r + 1;
  for (final e in left) {
    res.add(_AtomAt(e, Offset(x, _r + 1)));
    x += _r * 1.7;
  }
  res.add(_AtomAt(centerEl, Offset(x, _r + 1)));
  for (final e in right) {
    x += _r * 1.7;
    res.add(_AtomAt(e, Offset(x, _r + 1)));
  }
  return res;
}

class _AtomAt {
  const _AtomAt(this.element, this.at);
  final String element;
  final Offset at;
}

Color atomColor(String element) => switch (element) {
  'H' => const Color(0xFFFFFFFF),
  'O' => const Color(0xFFE5483B),
  'C' => const Color(0xFF4B5563),
  'N' => const Color(0xFF3B6FE5),
  'Cl' => const Color(0xFF2EA84F),
  _ => const Color(0xFFE0A526),
};

class MoleculePainter extends CustomPainter {
  MoleculePainter(this.atoms, [this.base]);
  final Map<String, int> atoms;

  /// 取页面的文字样式，保证字体（含 Web 上自带的字体）与页面一致。
  final TextStyle? base;

  @override
  void paint(Canvas canvas, Size size) {
    for (final a in _layout(atoms)) {
      final fill = atomColor(a.element);
      canvas.drawCircle(a.at, _r, Paint()..color = fill);
      canvas.drawCircle(
        a.at,
        _r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF334155),
      );
      final dark = fill.computeLuminance() < 0.45;
      final tp = TextPainter(
        text: TextSpan(
          text: a.element,
          style: (base ?? const TextStyle()).copyWith(
            fontFamily: LxTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: dark ? const Color(0xFFFFFFFF) : const Color(0xFF1E293B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, a.at - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(MoleculePainter old) =>
      old.atoms != atoms || old.base != base;
}

/// 一个粒子画出的原子（元素符号，按画面顺序），测试用来核对与化学式一致。
List<String> drawnElements(Map<String, int> atoms) => [
  for (final a in _layout(atoms)) a.element,
];
