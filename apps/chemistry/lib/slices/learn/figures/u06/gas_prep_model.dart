// 实验室制取气体：按反应物状态、反应条件选发生装置，按气体密度、溶解性选收集方法
// （课本 P152–P154，书页 145–147；氧气 P50–P51，书页 43–44；氢气 P174，书页 167）。

enum Generator { solidSolidHeat, solidLiquidCold }

enum Collector { upAir, downAir, water }

class GasInfo {
  const GasInfo({
    required this.name,
    required this.formula,
    required this.reaction,
    required this.generator,
    required this.denserThanAir,
    required this.solubleInWater,
    required this.fillTest,
  });

  final String name;
  final String formula;

  /// 反应的药品，如「大理石（石灰石）+ 稀盐酸」。
  final String reaction;
  final Generator generator;
  final bool denserThanAir;
  final bool solubleInWater;

  /// 验满的办法。
  final String fillTest;

  /// 可行的收集方法（课本的判断：能溶于水的不用排水法；比空气重向上排，比空气轻向下排）。
  Set<Collector> get validCollectors => {
    if (!solubleInWater) Collector.water,
    if (denserThanAir) Collector.upAir else Collector.downAir,
  };
}

const GasInfo gasCo2 = GasInfo(
  name: '二氧化碳',
  formula: 'CO₂',
  reaction: '大理石（或石灰石）+ 稀盐酸',
  generator: Generator.solidLiquidCold,
  denserThanAir: true,
  solubleInWater: true,
  fillTest: '燃着的木条放在集气瓶口，木条熄灭，说明已集满。',
);

const GasInfo gasO2 = GasInfo(
  name: '氧气',
  formula: 'O₂',
  reaction: '过氧化氢溶液 + 二氧化锰',
  generator: Generator.solidLiquidCold,
  denserThanAir: true,
  solubleInWater: false,
  fillTest: '用排水法，集气瓶口有大气泡冒出，说明已集满；向上排空气法用带火星的木条放瓶口。',
);

const GasInfo gasO2Heat = GasInfo(
  name: '氧气',
  formula: 'O₂',
  reaction: '高锰酸钾（加热）',
  generator: Generator.solidSolidHeat,
  denserThanAir: true,
  solubleInWater: false,
  fillTest: '用排水法，集气瓶口有大气泡冒出，说明已集满。',
);

const GasInfo gasH2 = GasInfo(
  name: '氢气',
  formula: 'H₂',
  reaction: '锌粒 + 稀硫酸',
  generator: Generator.solidLiquidCold,
  denserThanAir: false,
  solubleInWater: false,
  fillTest: '点燃前一定先验纯：用排水法收集一小试管，靠近火焰，声音很小说明较纯。',
);

String collectorName(Collector c) => switch (c) {
  Collector.upAir => '向上排空气法',
  Collector.downAir => '向下排空气法',
  Collector.water => '排水法',
};

String generatorName(Generator g) => switch (g) {
  Generator.solidSolidHeat => '固体加热型',
  Generator.solidLiquidCold => '固液常温型',
};

/// 选收集方法后的评语。
String collectorVerdict(GasInfo g, Collector c) {
  if (g.validCollectors.contains(c)) {
    return switch (c) {
      Collector.upAir => '对：${g.name}的密度比空气大，用向上排空气法。',
      Collector.downAir => '对：${g.name}的密度比空气小，用向下排空气法。',
      Collector.water => '对：${g.name}${g.solubleInWater ? '' : '难溶于水'}，可以用排水法。',
    };
  }
  switch (c) {
    case Collector.water:
      return '不行：${g.name}能溶于水，不能用排水法。';
    case Collector.upAir:
      return '不行：${g.name}的密度比空气小，向上排空气会跑掉。';
    case Collector.downAir:
      return '不行：${g.name}的密度比空气大，向下排空气收不满。';
  }
}
