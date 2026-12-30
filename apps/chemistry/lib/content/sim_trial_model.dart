import 'dart:math' as math;

/// 实践活动5（低碳行动方案）、实践活动6（家用燃料）的可调参数小模拟。
/// 课本两个活动只列任务、没有数据，这里的数值都是「相对值」的示意，只用来看趋势，
/// 不是课本数据，也不是真实排放量。

const lowCarbonStartYear = 2020;
const lowCarbonPeakYear = 2030;
const lowCarbonNeutralYear = 2060;

/// 四个旋钮（0～5 档）：减排侧 cleanEnergy、saving；吸收侧 trees、capture。
class LowCarbonPlan {
  const LowCarbonPlan({
    this.cleanEnergy = 0,
    this.saving = 0,
    this.trees = 0,
    this.capture = 0,
  });

  final int cleanEnergy; // 少用化石燃料、多用太阳能风能
  final int saving; // 推广节能产品和技术
  final int trees; // 植树造林、严禁乱砍滥伐
  final int capture; // 二氧化碳捕集、利用与封存

  LowCarbonPlan copyWith({
    int? cleanEnergy,
    int? saving,
    int? trees,
    int? capture,
  }) => LowCarbonPlan(
    cleanEnergy: cleanEnergy ?? this.cleanEnergy,
    saving: saving ?? this.saving,
    trees: trees ?? this.trees,
    capture: capture ?? this.capture,
  );
}

class LowCarbonYear {
  const LowCarbonYear(this.year, this.emit, this.absorb);
  final int year;
  final double emit; // 排放（相对值，2020 年 = 100）
  final double absorb; // 吸收（相对值）
  double get net => emit - absorb;
}

class LowCarbonResult {
  const LowCarbonResult({
    required this.years,
    required this.peakYear,
    required this.peakOk,
    required this.neutralOk,
    required this.advice,
  });
  final List<LowCarbonYear> years;
  final int peakYear; // 排放最高的那一年
  final bool peakOk; // 2030 年前排放不再增长
  final bool neutralOk; // 2060 年排放已被吸收抵消
  final String advice;
  bool get passed => peakOk && neutralOk;
}

LowCarbonResult runLowCarbon(LowCarbonPlan p) {
  // 减排越多，每年排放比「不管它」少得越多；措施逐年推开（线性）。
  final cut = math.min(0.85, p.cleanEnergy * 0.11 + p.saving * 0.06);
  final absorbMax = p.trees * 0.05 + p.capture * 0.07;
  final years = <LowCarbonYear>[];
  for (var y = lowCarbonStartYear; y <= lowCarbonNeutralYear; y += 2) {
    final t = (y - lowCarbonStartYear).toDouble();
    final ramp = t / (lowCarbonNeutralYear - lowCarbonStartYear);
    final emit = 100 * (1 + 0.012 * t) * (1 - cut * ramp);
    final absorb = 100 * absorbMax * ramp;
    years.add(LowCarbonYear(y, emit, absorb));
  }
  var peak = years.first;
  for (final e in years) {
    if (e.emit > peak.emit + 1e-9) peak = e;
  }
  final peakOk = peak.year <= lowCarbonPeakYear;
  final last = years.last;
  final neutralOk = last.net <= 0.5;
  final String advice;
  if (peakOk && neutralOk) {
    advice = '排放在 $lowCarbonPeakYear 年前停止增长，到 $lowCarbonNeutralYear 年剩下的排放被吸收抵消了：'
        '减排和增加吸收两头一起做，才能让二氧化碳的排放与吸收相互抵消。';
  } else if (!peakOk && !neutralOk) {
    advice = '排放要到 ${peak.year} 年才不再增长，$lowCarbonNeutralYear 年也还有净排放。'
        '先从减排侧加力：少用化石燃料、多用清洁能源，再推节能。';
  } else if (!peakOk) {
    advice = '$lowCarbonNeutralYear 年能抵消，但排放要到 ${peak.year} 年才不再增长，'
        '早期减排太慢。把少用化石燃料、推节能的档位再调高一点。';
  } else if (p.trees + p.capture == 0) {
    advice = '排放已在 $lowCarbonPeakYear 年前停止增长，但只减排、没有吸收，$lowCarbonNeutralYear 年仍有排放。'
        '排放不可能减到零，剩下的要靠植树造林、捕集封存来吸收。';
  } else {
    advice = '排放已在 $lowCarbonPeakYear 年前停止增长，但 $lowCarbonNeutralYear 年仍有净排放'
        '（还剩 ${last.net.toStringAsFixed(0)}）。再加大吸收（植树造林、捕集封存），或继续减排。';
  }
  return LowCarbonResult(
    years: years,
    peakYear: peak.year,
    peakOk: peakOk,
    neutralOk: neutralOk,
    advice: advice,
  );
}

/// 实践活动6：家用燃料。选燃料、调进风口、选通风，看火力、烟和一氧化碳。
class HomeFuel {
  const HomeFuel(this.id, this.name, this.desc, this.need, this.solid);
  final String id;
  final String name;
  final String desc;
  final int need; // 充分燃烧大约需要的进风口大小（0～100）
  final bool solid;
}

const homeFuels = <HomeFuel>[
  HomeFuel('gas', '天然气', '气体，和空气混得均匀，进风口开到中等就够', 45, false),
  HomeFuel('lpg', '液化石油气', '气体，需要的空气比天然气更多', 60, false),
  HomeFuel('coal', '煤块', '固体，块大、和空气接触面积小，需要的空气多', 80, true),
  HomeFuel('honeycomb', '蜂窝煤', '改变了煤的形态，孔多，接触面积大，空气容易进去', 65, true),
  HomeFuel('wood', '木柴', '固体，需要的空气介于气体和煤块之间', 70, true),
];

class FuelRun {
  const FuelRun({
    required this.heat,
    required this.smoke,
    required this.co,
    required this.passed,
    required this.advice,
  });
  final int heat; // 火力 0～100
  final int smoke; // 黑烟 0～100
  final int co; // 一氧化碳 0～100
  final bool passed;
  final String advice;
}

const fuelPassHeat = 60;
const fuelMaxBad = 15;

FuelRun runFuel(HomeFuel f, int air, bool ventilated) {
  final diff = air - f.need;
  final lack = diff < 0 ? -diff : 0; // 空气不够 → 不充分燃烧
  final excess = diff > 0 ? diff : 0; // 空气太多 → 带走热量
  final incomplete = math.min(100, lack * 3);
  final heat = math.max(0, math.min(100, 100 - lack * 2 - excess ~/ 1)).toInt();
  final smoke = f.solid ? math.min(100, incomplete) : incomplete ~/ 3;
  final co = incomplete;
  final badRoom = !ventilated && co > fuelMaxBad;
  final passed =
      heat >= fuelPassHeat && smoke <= fuelMaxBad && co <= fuelMaxBad && ventilated;
  final String advice;
  if (!ventilated && co > fuelMaxBad) {
    advice = '空气不够，燃烧不充分会生成有毒的一氧化碳，房间又不通风，危险！先开窗通风，再把进风口开大。';
  } else if (lack > 5) {
    advice = '进风口太小，空气不够，燃料没充分燃烧：火力弱、冒烟、还产生一氧化碳。把进风口开大一点。';
  } else if (excess > 25 && heat < fuelPassHeat) {
    advice = '进风口开得太大，多出来的空气把热量带走了，火力反而变弱，白白浪费燃料。适当关小一点。';
  } else if (!ventilated) {
    advice = '燃烧充分，但用燃料的房间也要保持通风，防止万一不充分燃烧产生的一氧化碳积在室内。打开通风再确认。';
  } else if (heat < fuelPassHeat) {
    advice = '火力还不够，进风口再调一调。';
  } else {
    advice = '进风口大小合适，燃料充分燃烧：火力足、不冒烟，也不产生一氧化碳；室内通风也开着。'
        '调进风口，就是调进入的空气量，让燃料充分燃烧。';
  }
  assert(!badRoom || !passed);
  return FuelRun(heat: heat, smoke: smoke, co: co, passed: passed, advice: advice);
}
