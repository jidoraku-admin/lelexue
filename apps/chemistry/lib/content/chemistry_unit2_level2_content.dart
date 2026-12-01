import 'question.dart';

/// 第二单元「空气和氧气」2★ 应用题（设计稿第 2 节 2★ 应用门槛，第 4 节首个切片）。
///
/// 与 1★ 识别题使用同一知识点（k001 至 k004），但情境换成实验中的应用与判断。
/// 每个知识点 6 题，满足 ChemistryScoring.minAttempts（不少于 5 题）。
/// 原创题干，不复制教材文字。草稿：题目上线前需真人审核（#23 审核第 5 条）。

/// k001 收集方法的安全提示（设计稿：无特殊安全红线，统一给出装置操作提示）。
const String u2CollectSafetyTip = '安全提示：收集结束后，先移出导管再熄灭热源，防止水倒吸。';

/// k002 过氧化氢制氧的安全提示（设计稿第 3 节）。
const String u2H2o2SafetyTip = '安全提示：注意滴加速度，防止冲出。';

/// k003 氧气检验的安全提示（设计稿第 3 节）。
const String u2TestSafetyTip = '安全提示：木条用后熄灭，不用明火。';

/// k004 木炭、铁丝燃烧的安全提示（设计稿第 3 节）。
const String u2BurnSafetyTip = '安全提示：铁丝燃烧时瓶底放少量水或细沙，不直视强光。';

final List<Question> u2Level2Questions = [
  // k001 氧气的收集方法
  Question(
    id: 'u2-l2-q1',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '用排水法可以收集氧气，主要依据是氧气具有的性质是？',
    options: ['不易溶于水', '密度比空气大', '能与水发生反应'],
    answerIndex: 0,
    explanation: '排水法依据气体不易溶于水。氧气不易溶于水，所以可以用排水法收集。\n$u2CollectSafetyTip',
  ),
  Question(
    id: 'u2-l2-q2',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '氧气可以用向上排空气法收集，依据是氧气的密度比空气？',
    options: ['大', '小', '相同'],
    answerIndex: 0,
    explanation: '密度比空气大的气体，可以用向上排空气法收集。氧气的密度比空气略大。\n$u2CollectSafetyTip',
  ),
  Question(
    id: 'u2-l2-q3',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '用排水法收集满氧气后，正确的停止操作顺序是？',
    options: ['先把导管移出水面，再熄灭酒精灯', '先熄灭酒精灯，再把导管移出水面', '两者同时进行，没有先后'],
    answerIndex: 0,
    explanation: '先移出导管可以防止水槽中的水倒吸进热的试管，避免试管炸裂。\n$u2CollectSafetyTip',
  ),
  Question(
    id: 'u2-l2-q4',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '若要收集较干燥的氧气，应选择哪种方法？',
    options: ['向上排空气法', '排水法', '向下排空气法'],
    answerIndex: 0,
    explanation: '排水法收集的气体会带有少量水蒸气，向上排空气法得到的氧气更干燥。\n$u2CollectSafetyTip',
  ),
  Question(
    id: 'u2-l2-q5',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '小明要收集一瓶较纯净的氧气，用于铁丝燃烧实验，最合适的方法是？',
    options: ['排水法', '向下排空气法', '向上排空气法'],
    answerIndex: 0,
    explanation: '排水法收集的氧气较纯净，有利于铁丝燃烧实验顺利进行。\n$u2CollectSafetyTip',
  ),
  Question(
    id: 'u2-l2-q6',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 2,
    prompt: '下列关于氧气收集的说法，正确的是？',
    options: [
      '氧气不易溶于水，可以用排水法收集',
      '氧气密度比空气小，只能用向下排空气法收集',
      '收集氧气时必须用排水法，不能用排空气法',
    ],
    answerIndex: 0,
    explanation: '氧气不易溶于水、密度比空气大，因此排水法和向上排空气法都可以收集。\n$u2CollectSafetyTip',
  ),

  // k002 过氧化氢制氧（二氧化锰作催化剂）
  Question(
    id: 'u2-l2-q7',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '用过氧化氢制氧时，如果忘记加入二氧化锰，最可能出现的现象是？',
    options: ['反应很慢，产生的氧气很少', '反应更快，产生更多氧气', '过氧化氢立即变成二氧化锰'],
    answerIndex: 0,
    explanation: '二氧化锰是催化剂，能加快过氧化氢分解。没有催化剂时，常温下分解很慢。\n$u2H2o2SafetyTip',
  ),
  Question(
    id: 'u2-l2-q8',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '反应结束后，回收的二氧化锰可以再次用于制氧，依据是？',
    options: ['反应前后二氧化锰的质量和化学性质没有改变', '二氧化锰已经变成了氧气', '二氧化锰会继续与过氧化氢反应生成氧气'],
    answerIndex: 0,
    explanation: '催化剂在反应前后质量和化学性质不变，所以可以回收再用。\n$u2H2o2SafetyTip',
  ),
  Question(
    id: 'u2-l2-q9',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '加入二氧化锰后，过氧化氢溶液分解加快，那么生成氧气的质量会怎样？',
    options: ['比不加时多', '与不加时相同，只是反应更快', '比不加时少'],
    answerIndex: 1,
    explanation: '催化剂只改变反应速率，不改变生成物的质量。生成氧气的多少由过氧化氢的量决定。\n$u2H2o2SafetyTip',
  ),
  Question(
    id: 'u2-l2-q10',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '若想控制产生氧气的速率，最合适的操作是？',
    options: ['控制滴加过氧化氢溶液的速度', '把试管的长度加长', '增加试管中二氧化锰的用量'],
    answerIndex: 0,
    explanation: '控制滴加速度可以调节反应速率，同时也能防止反应过于剧烈而冲出。\n$u2H2o2SafetyTip',
  ),
  Question(
    id: 'u2-l2-q11',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '用过氧化氢制氧不需要加热，主要原因是？',
    options: ['加入催化剂后，常温下过氧化氢也能较快分解', '过氧化氢必须在高温下才能分解', '过氧化氢本身就是氧气'],
    answerIndex: 0,
    explanation: '二氧化锰能降低反应所需条件，使过氧化氢在常温下较快分解放出氧气。\n$u2H2o2SafetyTip',
  ),
  Question(
    id: 'u2-l2-q12',
    knowledgePointId: 'chemistry.g9.v1.u02.k002',
    level: 2,
    prompt: '小华制氧时发现气泡太多，几乎要冲出试管。下列做法合理的是？',
    options: ['减少过氧化氢溶液的用量或减慢滴加速度', '再加入更多的二氧化锰', '把导管口朝向同学，便于观察'],
    answerIndex: 0,
    explanation:
        '反应太剧烈时应减慢速率或减少药品用量。加入更多二氧化锰会让反应更剧烈，导管口也不能对着人。\n$u2H2o2SafetyTip',
  ),

  // k003 氧气的检验
  Question(
    id: 'u2-l2-q13',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '用带火星的木条检验一瓶气体，木条复燃。这说明该气体？',
    options: ['含有较多的氧气，但不一定是纯净的氧气', '一定是纯净的氧气', '一定是二氧化碳'],
    answerIndex: 0,
    explanation: '木条复燃说明氧气含量较多，要确定是否纯净还需要进一步检验。\n$u2TestSafetyTip',
  ),
  Question(
    id: 'u2-l2-q14',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '把带火星的木条伸入装有空气的集气瓶中，木条不复燃，说明？',
    options: ['空气中氧气的含量较低，不足以使木条复燃', '空气中没有氧气', '木条已经熄灭，与氧气无关'],
    answerIndex: 0,
    explanation: '空气中氧气约占五分之一，含量不足以使带火星的木条复燃。\n$u2TestSafetyTip',
  ),
  Question(
    id: 'u2-l2-q15',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '用排水法收集的氧气，带火星木条放在瓶口却没有复燃，最可能的原因是？',
    options: ['瓶中氧气含量不足，或木条的火星已经熄灭', '氧气不能使木条复燃', '集气瓶内有二氧化碳'],
    answerIndex: 0,
    explanation: '木条复燃需要火星仍然明亮，且瓶中氧气足够多。应重新点燃木条并确认氧气已收集满。\n$u2TestSafetyTip',
  ),
  Question(
    id: 'u2-l2-q16',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '检验氧气时，带火星的木条应该怎样放置？',
    options: ['放在集气瓶口附近，观察是否复燃', '点燃后伸入瓶底', '吹灭火焰后再伸入瓶中'],
    answerIndex: 0,
    explanation: '检验氧气要把带火星的木条放在瓶口，观察木条是否复燃，而不是伸入瓶底或用明火点燃。\n$u2TestSafetyTip',
  ),
  Question(
    id: 'u2-l2-q17',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '氧气和空气都是无色无味的气体，区分它们最合适的方法是？',
    options: ['用带火星的木条放在瓶口，对比是否复燃', '闻气味', '观察颜色'],
    answerIndex: 0,
    explanation: '氧气与空气的颜色、气味都相近，只能用助燃性来区分。不能用闻气味的方法检验气体。\n$u2TestSafetyTip',
  ),
  Question(
    id: 'u2-l2-q18',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 2,
    prompt: '木条能在氧气中复燃，原因是？',
    options: ['氧气具有助燃性，使木条的温度升高并继续燃烧', '氧气能与木条中的水反应', '氧气本身是可燃性气体'],
    answerIndex: 0,
    explanation: '氧气支持燃烧（助燃），使带火星的木条重新燃烧。氧气本身不燃烧。\n$u2TestSafetyTip',
  ),

  // k004 木炭、铁丝在氧气中燃烧
  Question(
    id: 'u2-l2-q19',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '铁丝在氧气中燃烧前，集气瓶底部要放少量水或细沙，原因是？',
    options: ['防止高温熔融物溅落，使瓶底炸裂', '增加氧气的含量', '防止铁丝生锈'],
    answerIndex: 0,
    explanation: '铁丝燃烧时生成的高温熔融物会溅落，所以要先在瓶底放少量水或细沙。\n$u2BurnSafetyTip',
  ),
  Question(
    id: 'u2-l2-q20',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '木炭在氧气中比在空气中燃烧得更剧烈，主要原因是？',
    options: ['氧气的浓度更高', '氧气中含有更多的热量', '木炭在氧气中变成了另一种物质'],
    answerIndex: 0,
    explanation: '氧气浓度越高，燃烧越剧烈。空气中氧气约占五分之一，纯氧中氧气浓度高得多。\n$u2BurnSafetyTip',
  ),
  Question(
    id: 'u2-l2-q21',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '木炭燃烧后，向集气瓶中加入澄清石灰水并振荡，石灰水变浑浊。这说明？',
    options: ['生成了二氧化碳', '生成了氧气', '生成了水'],
    answerIndex: 0,
    explanation: '二氧化碳能使澄清石灰水变浑浊，因此木炭燃烧生成了二氧化碳。\n$u2BurnSafetyTip',
  ),
  Question(
    id: 'u2-l2-q22',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '做铁丝燃烧实验时，把铁丝绕成螺旋状并系上火柴梗，目的是？',
    options: ['利用火柴梗引燃铁丝，螺旋状便于铁丝充分受热', '增加铁丝的质量', '防止铁丝生锈'],
    answerIndex: 0,
    explanation: '火柴梗燃烧能引燃铁丝；螺旋状的铁丝受热更充分，便于持续燃烧。\n$u2BurnSafetyTip',
  ),
  Question(
    id: 'u2-l2-q23',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '下列关于氧气中燃烧现象的描述，正确的是？',
    options: ['木炭在氧气中燃烧，产生大量白烟', '铁丝在氧气中剧烈燃烧，火星四射', '铁丝在氧气中燃烧，发出淡蓝色火焰'],
    answerIndex: 1,
    explanation:
        '铁丝在氧气中燃烧时剧烈，火星四射；木炭燃烧发出白光，不产生白烟；淡蓝色火焰是硫燃烧的现象。\n$u2BurnSafetyTip',
  ),
  Question(
    id: 'u2-l2-q24',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 2,
    prompt: '铁丝在氧气中燃烧，生成的黑色固体是？',
    options: ['四氧化三铁', '氧化铁（红色固体）', '水'],
    answerIndex: 0,
    explanation: '铁在氧气中燃烧生成黑色的四氧化三铁，文字表达式为：铁 + 氧气 → 四氧化三铁。\n$u2BurnSafetyTip',
  ),
];
