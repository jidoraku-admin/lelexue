// 微观示意图的数据：分子由哪些原子、原子怎么摆。画图和测试都读这里，
// 保证「变化前后原子种类和个数相等」「分子里原子相切」不会画错（C-IN-341）。
import 'dart:ui' show Offset;

import '../../content/atom_palette.dart';

/// 一个分子（或单个原子）：原子元素符号与相对位置（单位 pm，分子中心为原点，沿水平方向排开）。
class MolSpec {
  const MolSpec(this.atoms, this.centers);
  final List<String> atoms;
  final List<Offset> centers;

  /// 双原子分子：两原子球相切，整体居中。
  factory MolSpec.diatomic(String a, String b) {
    final d = atomRadiusOf(a) + atomRadiusOf(b);
    return MolSpec([a, b], [Offset(-d / 2, 0), Offset(d / 2, 0)]);
  }

  /// 单个原子。
  factory MolSpec.atom(String a) => MolSpec([a], const [Offset.zero]);

  /// 外接半宽（pm）。
  double get halfWidth {
    var m = 0.0;
    for (var i = 0; i < atoms.length; i++) {
      m = m > centers[i].dx.abs() + atomRadiusOf(atoms[i])
          ? m
          : centers[i].dx.abs() + atomRadiusOf(atoms[i]);
    }
    return m;
  }
}

/// 一个阶段：若干分子（或原子）。
class MicroStage {
  const MicroStage(this.mols);
  final List<MolSpec> mols;

  Map<String, int> get atomCounts {
    final m = <String, int>{};
    for (final mol in mols) {
      for (final a in mol.atoms) {
        m[a] = (m[a] ?? 0) + 1;
      }
    }
    return m;
  }
}

/// 氢气在氯气中燃烧生成氯化氢（课本 P68 思考与讨论）：H₂ + Cl₂ → 分子分成原子 → 2 HCl。
/// 前后原子都是 2 个 H、2 个 Cl。
final List<MicroStage> hclReaction = [
  MicroStage([MolSpec.diatomic('H', 'H'), MolSpec.diatomic('Cl', 'Cl')]),
  MicroStage([
    MolSpec.atom('H'),
    MolSpec.atom('H'),
    MolSpec.atom('Cl'),
    MolSpec.atom('Cl'),
  ]),
  MicroStage([MolSpec.diatomic('H', 'Cl'), MolSpec.diatomic('H', 'Cl')]),
];

/// 碳原子的构成（课本 P72–P73）：6 个质子、6 个中子、核外 6 个电子，分两层 2 + 4。
const int kCarbonProtons = 6;
const int kCarbonNeutrons = 6;
const List<int> kCarbonShells = [2, 4];
