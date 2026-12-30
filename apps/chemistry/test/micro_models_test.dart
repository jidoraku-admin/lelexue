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

  test('碳原子：质子数等于核外电子数，电子层 2 + 4', () {
    expect(kCarbonProtons, kCarbonShells.reduce((a, b) => a + b));
    expect(kCarbonShells, [2, 4]);
    expect(kCarbonNeutrons, 6);
  });
}
