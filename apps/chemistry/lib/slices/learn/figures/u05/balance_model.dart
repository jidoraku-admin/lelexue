// 质量守恒演示的数据与算式（课本 P117–P121，书页 110–114：铜粉加热、铁钉与硫酸铜、
// 实验 5-1 碳酸钠与盐酸、实验 5-2 镁条燃烧）。画图和测试都读这里。
// 课本只给了装置和现象，没有给出具体质量；下面的数都按化学方程式的质量比取 0.1 摩尔一份，
// 只作「示意读数」，页面上写明。

/// 一种参与者：名字、质量（g，示意）、是不是来自空气、是不是气体。
class Part {
  const Part(this.name, this.mass, {this.fromAir = false, this.gas = false});
  final String name;
  final double mass;

  /// 空气里的反应物（敞口时不在天平上，反应时从空气进来）。
  final bool fromAir;

  /// 气体产物（敞口时会跑掉）。
  final bool gas;
}

class BalanceCase {
  const BalanceCase({
    required this.id,
    required this.title,
    required this.vessel,
    required this.reactants,
    required this.products,
  });

  final String id;
  final String title;

  /// 容器（含天平上其余不变的东西）的质量。
  final double vessel;
  final List<Part> reactants;
  final List<Part> products;

  double get reactantTotal => reactants.fold(0.0, (a, p) => a + p.mass);
  double get productTotal => products.fold(0.0, (a, p) => a + p.mass);

  /// 按反应物质量守恒，产物总质量必须等于反应物总质量（测试检查）。
  bool get balanced => (reactantTotal - productTotal).abs() < 1e-9;

  bool get hasGas => products.any((p) => p.gas);
  bool get usesAir => reactants.any((p) => p.fromAir);

  /// 天平示数。[after] 为反应后，[sealed] 为密闭。
  double reading({required bool after, required bool sealed}) {
    var m = vessel;
    for (final p in reactants) {
      // 来自空气的反应物：密闭时一开始就在容器里；敞口时反应前不在天平上。
      if (!p.fromAir || sealed) m += p.mass;
    }
    if (!after) return m;
    if (!sealed) {
      // 敞口：空气反应物进来、气体产物跑出去。
      for (final p in reactants) {
        if (p.fromAir) m += p.mass;
      }
      for (final p in products) {
        if (p.gas) m -= p.mass;
      }
    }
    return m;
  }

  /// 反应后与反应前示数之差（正表示变重）。
  double change({required bool sealed}) =>
      reading(after: true, sealed: sealed) -
      reading(after: false, sealed: sealed);
}

/// 方案一：铜粉在密闭容器里加热，生成氧化铜。2Cu + O₂ → 2CuO（64×2 : 32 : 80×2，取 0.1 摩尔铜）。
const BalanceCase caseCopper = BalanceCase(
  id: 'copper',
  title: '铜粉加热',
  vessel: 50.0,
  reactants: [Part('铜粉', 6.4), Part('氧气', 1.6, fromAir: true)],
  products: [Part('氧化铜', 8.0)],
);

/// 方案二：铁钉放进硫酸铜溶液。Fe + CuSO₄ → Cu + FeSO₄（取 0.1 摩尔）。
const BalanceCase caseIronNail = BalanceCase(
  id: 'iron',
  title: '铁钉与硫酸铜溶液',
  vessel: 50.0,
  reactants: [Part('铁钉', 5.6), Part('硫酸铜溶液', 40.0)],
  products: [Part('铜', 6.4), Part('硫酸亚铁溶液', 39.2)],
);

/// 实验 5-1：碳酸钠与盐酸。Na₂CO₃ + 2HCl → 2NaCl + H₂O + CO₂↑（0.1 摩尔碳酸钠）。
const BalanceCase caseCarbonate = BalanceCase(
  id: 'carbonate',
  title: '碳酸钠与稀盐酸',
  vessel: 50.0,
  reactants: [Part('碳酸钠粉末', 10.6), Part('稀盐酸', 40.0)],
  products: [Part('氯化钠溶液', 46.2), Part('二氧化碳', 4.4, gas: true)],
);

/// 实验 5-2：镁条在空气中燃烧。2Mg + O₂ → 2MgO（0.1 摩尔镁）。
const BalanceCase caseMagnesium = BalanceCase(
  id: 'magnesium',
  title: '镁条燃烧',
  vessel: 50.0,
  reactants: [Part('镁条', 2.4), Part('氧气', 1.6, fromAir: true)],
  products: [Part('氧化镁', 4.0)],
);
