import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import '../../content/particle_bench_model.dart';

/// 搭原子台的画面：中间是原子核（质子、中子），外面按层放电子（每层最多 2、8、8 个，先内后外）。
/// 台面上随时显示核电荷数、电子数和整体带电情况，粒子 id 固定为 p（质子）、n（中子）、e（电子）。
List<int> electronShells(int electrons) {
  const caps = [2, 8, 8, 18];
  final out = <int>[];
  var left = electrons;
  for (final c in caps) {
    if (left <= 0) break;
    final k = math.min(left, c);
    out.add(k);
    left -= k;
  }
  return out;
}

/// 整体带电的文字：质子数与电子数之差。
String atomChargeText(int protons, int electrons) {
  final d = protons - electrons;
  if (protons == 0 && electrons == 0) return '台面上还没有粒子';
  if (d == 0) return '质子数 = 电子数，整体不显电性';
  return d > 0
      ? '电子比质子少 $d 个，整体带 $d 个单位正电荷'
      : '电子比质子多 ${-d} 个，整体带 ${-d} 个单位负电荷';
}

class AtomView extends StatelessWidget {
  const AtomView({super.key, required this.state});

  final BenchState state;

  @override
  Widget build(BuildContext context) {
    final p = state['p'] ?? 0;
    final n = state['n'] ?? 0;
    final e = state['e'] ?? 0;
    final shells = electronShells(e);
    final summary =
        '原子模型：质子 $p 个，中子 $n 个，电子 $e 个，核电荷数 $p，'
        '电子层排布 ${shells.isEmpty ? '无' : shells.join('、')}，${atomChargeText(p, e)}';
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: Container(
          key: const Key('atom-view'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F7FF),
            border: Border.all(color: const Color(0xFFB7CBE6)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 200,
                width: double.infinity,
                child: CustomPaint(painter: _AtomPainter(p, n, e)),
              ),
              Text(
                '核电荷数 +$p　电子数 $e　电子层排布 ${shells.isEmpty ? '—' : shells.join('、')}',
                key: const Key('atom-readout'),
                style: const TextStyle(fontSize: 14, color: LxColors.text),
              ),
              Text(
                atomChargeText(p, e),
                key: const Key('atom-charge'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: LxColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtomPainter extends CustomPainter {
  _AtomPainter(this.p, this.n, this.e);
  final int p;
  final int n;
  final int e;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final shells = electronShells(e);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF9FB4D1);
    final radii = [52.0, 72.0, 92.0, 98.0];
    for (var i = 0; i < math.max(shells.length, 2); i++) {
      canvas.drawCircle(c, radii[i], ring);
    }
    for (var i = 0; i < shells.length; i++) {
      final k = shells[i];
      for (var j = 0; j < k; j++) {
        final a = -math.pi / 2 + 2 * math.pi * j / k;
        final pos = c + Offset(math.cos(a), math.sin(a)) * radii[i];
        canvas.drawCircle(pos, 5, Paint()..color = const Color(0xFF2F7DD1));
      }
    }
    // 原子核：质子（红）与中子（灰）按个数排在核里。
    canvas.drawCircle(c, 34, Paint()..color = const Color(0xFFFFF3E0));
    canvas.drawCircle(
      c,
      34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFD9A441),
    );
    final total = p + n;
    for (var i = 0; i < total; i++) {
      final r = 5.0 * math.sqrt(i + 0.5) * 1.6;
      final a = i * 2.399963;
      final pos = c + Offset(math.cos(a), math.sin(a)) * math.min(r, 27);
      canvas.drawCircle(
        pos,
        4,
        Paint()
          ..color = i < p ? const Color(0xFFE5534B) : const Color(0xFF9AA5B1),
      );
    }
  }

  @override
  bool shouldRepaint(_AtomPainter o) => o.p != p || o.n != n || o.e != e;
}
