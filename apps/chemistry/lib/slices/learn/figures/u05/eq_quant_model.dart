// 化学方程式里的量：粒子个数比、质量比（课本 P124–P128，书页 117–121）。
// 相对原子质量取课本常用值：H 1、C 12、O 16、Ca 40。

const Map<String, int> kRelAtomMass = {'H': 1, 'C': 12, 'O': 16, 'Ca': 40};

class QuantSpecies {
  const QuantSpecies(this.formula, this.atoms, this.coef, {required this.product});
  final String formula;
  final Map<String, int> atoms;
  final int coef;
  final bool product;

  /// 相对分子质量。
  int get mr =>
      atoms.entries.fold(0, (a, e) => a + (kRelAtomMass[e.key] ?? 0) * e.value);

  /// 质量比里的份数 = 化学计量数 × 相对分子质量。
  int get share => coef * mr;
}

class QuantEq {
  const QuantEq(this.title, this.species, this.condition);
  final String title;
  final List<QuantSpecies> species;
  final String condition;

  int get reactantShare =>
      species.where((s) => !s.product).fold(0, (a, s) => a + s.share);
  int get productShare =>
      species.where((s) => s.product).fold(0, (a, s) => a + s.share);

  /// 两边的质量份数相等，就是质量守恒。
  bool get conserved => reactantShare == productShare;

  /// 已知第 [i] 种物质质量 [m]，求第 [j] 种物质的质量：m × share_j / share_i。
  double massOf(int j, int i, double m) => m * species[j].share / species[i].share;
}

const QuantEq quantH2Burn = QuantEq('氢气燃烧', [
  QuantSpecies('H₂', {'H': 2}, 2, product: false),
  QuantSpecies('O₂', {'O': 2}, 1, product: false),
  QuantSpecies('H₂O', {'H': 2, 'O': 1}, 2, product: true),
], '点燃');

/// 煅烧石灰石（课本 P128，书页 121 例题 2）：CaCO₃ 高温 → CaO + CO₂↑。
const QuantEq quantLimestone = QuantEq('煅烧石灰石', [
  QuantSpecies('CaCO₃', {'Ca': 1, 'C': 1, 'O': 3}, 1, product: false),
  QuantSpecies('CaO', {'Ca': 1, 'O': 1}, 1, product: true),
  QuantSpecies('CO₂', {'C': 1, 'O': 2}, 1, product: true),
], '高温');
