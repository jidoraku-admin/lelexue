// 「原子重新组合」演示的数据：每个阶段是一组分子（或单个原子）及其摆放位置；
// 各阶段按元素符号逐个对应，保证前后原子种类和个数一样（测试检查）。
import 'dart:ui' show Offset;

import '../micro_models.dart';

/// 一个分子（或原子）放在哪里。位置单位 pm，和 MolSpec 里的原子坐标同一把尺。
class MolPlacement {
  const MolPlacement(this.mol, this.center);
  final MolSpec mol;
  final Offset center;
}

class RearrangeAtom {
  RearrangeAtom(this.sym, this.positions);
  final String sym;

  /// 每个阶段里这个原子的位置（pm）。
  final List<Offset> positions;
}

class RearrangeSpec {
  RearrangeSpec({
    required this.title,
    required this.stageLabels,
    required this.stageNotes,
    required this.stages,
    required this.equation,
    this.condition = '',
  }) : atoms = _build(stages);

  final String title;
  final List<String> stageLabels;

  /// 每个阶段下面的一句话。
  final List<String> stageNotes;
  final List<List<MolPlacement>> stages;

  /// 图上方写的化学方程式或文字式（程序写字）。
  /// 方程式，左右用「＝」隔开；条件另放在等号上方。
  final String equation;
  final String condition;
  final List<RearrangeAtom> atoms;

  static List<RearrangeAtom> _build(List<List<MolPlacement>> stages) {
    // 每个阶段：元素符号 → 原子位置列表（按出现顺序）。
    final perStage = <Map<String, List<Offset>>>[];
    for (final st in stages) {
      final m = <String, List<Offset>>{};
      for (final pl in st) {
        for (var i = 0; i < pl.mol.atoms.length; i++) {
          (m[pl.mol.atoms[i]] ??= []).add(pl.center + pl.mol.centers[i]);
        }
      }
      perStage.add(m);
    }
    final out = <RearrangeAtom>[];
    final syms = perStage.first.keys.toList();
    for (final s in syms) {
      final n = perStage.first[s]!.length;
      for (var k = 0; k < n; k++) {
        out.add(
          RearrangeAtom(s, [
            for (final m in perStage) m[s]![k], // 个数不等会抛错，被测试发现
          ]),
        );
      }
    }
    return out;
  }

  /// 某阶段各元素的原子个数。
  Map<String, int> countsAt(int stage) {
    final m = <String, int>{};
    for (final pl in stages[stage]) {
      for (final a in pl.mol.atoms) {
        m[a] = (m[a] ?? 0) + 1;
      }
    }
    return m;
  }

  /// 外接框（pm）。
  ({double minX, double maxX, double minY, double maxY}) get bounds {
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final a in atoms) {
      for (final p in a.positions) {
        minX = p.dx < minX ? p.dx : minX;
        maxX = p.dx > maxX ? p.dx : maxX;
        minY = p.dy < minY ? p.dy : minY;
        maxY = p.dy > maxY ? p.dy : maxY;
      }
    }
    return (minX: minX, maxX: maxX, minY: minY, maxY: maxY);
  }
}
