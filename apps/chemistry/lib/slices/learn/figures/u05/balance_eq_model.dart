// 配平化学方程式演示的数据与算式（课本 P125–P126，书页 118–119：书写原则、步骤、最小公倍数法）。
// 画图和测试读同一份：两边各元素原子个数 = 系数 × 化学式里该元素的下标。

class EqSpecies {
  const EqSpecies(this.formula, this.atoms, {required this.product, this.gas = false});

  /// 化学式（下标用 Unicode 下标字符，字体里有）。
  final String formula;
  final Map<String, int> atoms;
  final bool product;

  /// 生成物是气体，写在化学式右边标「↑」（课本 P126）。
  final bool gas;
}

/// 一个预设：点一下把系数设成这样，并写一句话。
class EqPreset {
  const EqPreset(this.label, this.coefs, this.note, {this.plain = false});
  final String label;

  /// 还没写条件和状态符号：中间只画短线。
  final bool plain;
  final List<int> coefs;
  final String note;
}

class EqSpec {
  const EqSpec({
    required this.title,
    required this.species,
    required this.answer,
    required this.condition,
    required this.start,
    this.presets = const [],
    this.hint = '',
  });

  final String title;
  final List<EqSpecies> species;

  /// 配平后的系数（课本答案）。
  final List<int> answer;

  /// 反应条件，如「点燃」。
  final String condition;
  final List<int> start;
  final List<EqPreset> presets;
  final String hint;

  /// 某一边某元素的原子个数。
  int count(List<int> coefs, String sym, {required bool product}) {
    var n = 0;
    for (var i = 0; i < species.length; i++) {
      if (species[i].product == product) {
        n += coefs[i] * (species[i].atoms[sym] ?? 0);
      }
    }
    return n;
  }

  List<String> get elements {
    final s = <String>[];
    for (final sp in species) {
      for (final e in sp.atoms.keys) {
        if (!s.contains(e)) s.add(e);
      }
    }
    return s;
  }

  bool balanced(List<int> coefs) => elements.every(
    (e) =>
        count(coefs, e, product: false) == count(coefs, e, product: true),
  );

  /// 配平且系数互质才算最简整数比；这里只判断配平。
  List<String> unbalanced(List<int> coefs) => [
    for (final e in elements)
      if (count(coefs, e, product: false) != count(coefs, e, product: true)) e,
  ];
}

/// 氢气燃烧：H₂ + O₂ → H₂O，答案 2 : 1 : 2。
const EqSpec eqWater = EqSpec(
  title: '氢气燃烧',
  species: [
    EqSpecies('H₂', {'H': 2}, product: false),
    EqSpecies('O₂', {'O': 2}, product: false),
    EqSpecies('H₂O', {'H': 2, 'O': 1}, product: true),
  ],
  answer: [2, 1, 2],
  condition: '点燃',
  start: [1, 1, 1],
  hint: '改系数，不改化学式：H₂O 不能写成 H₂O₂，那是另一种物质。',
);

/// 过氧化氢分解（二氧化锰作催化剂）：H₂O₂ → H₂O + O₂↑，答案 2 : 2 : 1（课本 P127 思考与讨论）。
const EqSpec eqPeroxide = EqSpec(
  title: '过氧化氢分解制氧气',
  species: [
    EqSpecies('H₂O₂', {'H': 2, 'O': 2}, product: false),
    EqSpecies('H₂O', {'H': 2, 'O': 1}, product: true),
    EqSpecies('O₂', {'O': 2}, product: true, gas: true),
  ],
  answer: [2, 2, 1],
  condition: '二氧化锰',
  start: [1, 1, 1],
  presets: [
    EqPreset('一写', [1, 1, 1], '一写：根据事实写出反应物和生成物的化学式，中间先画短线。', plain: true),
    EqPreset('二配', [2, 2, 1], '二配：在化学式前面配系数，使两边各原子个数相等，再把短线改成等号。', plain: true),
    EqPreset('三注', [2, 2, 1], '三注：注明反应条件（二氧化锰作催化剂），生成的气体在化学式右边标「↑」。'),
  ],
);

/// 红磷燃烧（课本 P126 资料卡片，最小公倍数法）：P + O₂ → P₂O₅，答案 4 : 5 : 2。
const EqSpec eqPhosphorus = EqSpec(
  title: '红磷燃烧：最小公倍数法',
  species: [
    EqSpecies('P', {'P': 1}, product: false),
    EqSpecies('O₂', {'O': 2}, product: false),
    EqSpecies('P₂O₅', {'P': 2, 'O': 5}, product: true),
  ],
  answer: [4, 5, 2],
  condition: '点燃',
  start: [1, 1, 1],
  presets: [
    EqPreset('① 看氧', [1, 1, 1], '先看原子个数相差最多的氧：左边 2 个、右边 5 个，最小公倍数是 10。'),
    EqPreset('② 配氧', [1, 5, 2], 'O₂ 前面配 5，P₂O₅ 前面配 2，两边的氧都是 10 个。'),
    EqPreset('③ 配磷', [4, 5, 2], '右边有 4 个磷原子，P 前面配 4，左边也是 4 个。'),
    EqPreset('④ 检查', [4, 5, 2], '检查：磷 4 = 4，氧 10 = 10，两边各原子个数相等，配平了。'),
  ],
);
