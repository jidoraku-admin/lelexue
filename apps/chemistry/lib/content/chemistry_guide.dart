/// 向导台词（设计稿 docs/product/chemistry.md 第 4.5 节，原创，不引用教材原文）。
///
/// 烧杯为第一单元起的通用向导；氧博士为第二单元负责人（虚构角色）。
/// 台词上线前须随题库由真人审核（#23 审核第 5 条），上线前须法务复核。
library;

/// 烧杯：开场（每个练习页第一题之前显示）。
const String guideOpeningLine = '今天先看安全提示，再开始实验。';

/// 仪器配对答错时的原理点评（C1-03-d）：按用途记仪器，不扣分。
const String guideMatchWrongLine = '没关系，不扣分。看清仪器的用途特点，再配一次就记住了。';

/// 烧杯：出错（答错后显示，与原理解释一起给出，不扣分）。
const String guideWrongLine = '没关系，我们再看一次装置的特点。';

/// 2★ 下落选择答错时的原理点评（C1-05-d）：判断依据是有无新物质生成，不扣分。
const String guideLevel2WrongLine = '没关系，不扣分。判断依据是有没有新物质生成，而不是看到的现象。';

/// 烧杯：通关（练习页全部答完后显示）。
const String guideClearedLine = '你已经能根据性质选择合适的方法了。';

/// 氧博士（第二单元）：开场。
const String unit2OpeningLine = '收集氧气前，先想想它的密度和溶解性。';

/// 氧博士（第二单元）：通关。
const String unit2ClearedLine = '下次可以换一种装置，再验证一遍。';

/// 烧杯：固定安全提示（每个练习页每一题顶部显示，设计稿第 4.5 节）。
const String guideSafetyLine = '实验中不直视强光，手不靠近热源。';
