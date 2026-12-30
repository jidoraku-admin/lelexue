import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/atom_palette.dart';
import 'package:lelexue_chemistry/slices/learn/micro_models.dart';

void main() {
  test('氢气与氯气反应：每一格原子种类和个数都相同（原子守恒）', () {
    final first = hclReaction.first.atomCounts;
    expect(first, {'H': 2, 'Cl': 2});
    for (final st in hclReaction) {
      expect(st.atomCounts, first);
    }
  });

  test('分子里的原子球相切（距离等于两个半径之和），不重叠不分开', () {
    for (final st in hclReaction) {
      for (final m in st.mols) {
        if (m.atoms.length != 2) continue;
        final d = (m.centers[0] - m.centers[1]).distance;
        expect(
          d,
          closeTo(atomRadiusOf(m.atoms[0]) + atomRadiusOf(m.atoms[1]), 1e-9),
        );
      }
    }
  });

  test('原子大小：H 最小，Cl 比 H 大，Na 比 Cl 大；课里用到的元素都登记了颜色和半径', () {
    expect(atomRadiusOf('H') < atomRadiusOf('Cl'), isTrue);
    expect(atomRadiusOf('Cl') < atomRadiusOf('Na'), isTrue);
    for (final sym in const [
      'H',
      'C',
      'N',
      'O',
      'Na',
      'Mg',
      'Al',
      'Si',
      'P',
      'S',
      'Cl',
      'K',
      'Ca',
      'Fe',
      'Cu',
      'Zn',
    ]) {
      expect(kAtomColor.containsKey(sym), isTrue, reason: sym);
      expect(kAtomRadiusPm.containsKey(sym), isTrue, reason: sym);
    }
  });

  test('不同元素的颜色互不相同（同色只属于同一种原子）', () {
    final seen = <int, String>{};
    for (final e in kAtomColor.entries) {
      final v = e.value.toARGB32();
      expect(seen.containsKey(v), isFalse, reason: '${e.key} 与 ${seen[v]} 同色');
      seen[v] = e.key;
    }
  });

  test('三种含氧物质：氧气 O₂、水 H₂O、二氧化碳 CO₂，每个分子里都有氧原子，个数对', () {
    final m = oxygenInThreeSubstances;
    expect(m.map((e) => e.atoms.where((a) => a == 'O').length), [2, 1, 2]);
    expect(m[1].atoms.where((a) => a == 'H').length, 2);
    expect(m[2].atoms.where((a) => a == 'C').length, 1);
    for (final mol in m) {
      expect(mol.atoms.length, mol.centers.length);
    }
  });

  test('水分子里两个氢与氧相切，夹角 104.5°', () {
    final w = MolSpec.water();
    for (var i = 1; i <= 2; i++) {
      expect(
        (w.centers[i] - w.centers[0]).distance,
        closeTo(atomRadiusOf('O') + atomRadiusOf('H'), 1e-9),
      );
    }
    final a = w.centers[1] - w.centers[0];
    final b = w.centers[2] - w.centers[0];
    final cos = (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
    expect(math.acos(cos) * 180 / math.pi, closeTo(104.5, 1e-6));
  });

  test('碳原子：质子数等于核外电子数，电子层 2 + 4', () {
    expect(kCarbonProtons, kCarbonShells.reduce((a, b) => a + b));
    expect(kCarbonShells, [2, 4]);
    expect(kCarbonNeutrons, 6);
  });
}
