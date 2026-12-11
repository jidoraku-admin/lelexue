import 'question.dart';

/// 首个切片的题目（第二单元「空气和氧气」）。原创题干。
///
/// E1 对应 chemistry.g9.v1.u02.k001（氧气收集方法）
/// E2 对应 chemistry.g9.v1.u02.k002（过氧化氢制氧，二氧化锰作催化剂）。
///   第一版为学科内「选择条件、预测现象、看真实结果」，框架第二批上线后改为拖拽组装（#197）。
/// E3 对应 chemistry.g9.v1.u02.k003（氧气检验，现象预测）
/// E4 对应 chemistry.g9.v1.u02.k004（木炭、铁丝在氧气中燃烧，现象预测；设计稿第 4 节「后续切片」）
final List<Question> e1Questions = [
  Question(
    id: 'e1-q1',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '收集较纯净的氧气，最好选择哪种方法？',
    options: ['排水法', '向上排空气法', '向下排空气法'],
    answerIndex: 0,
    explanation: '氧气不易溶于水，用排水法收集得到的气体较纯净。',
  ),
  Question(
    id: 'e1-q2',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '用排水法收集氧气，什么时候开始收集？',
    options: ['刚开始冒出气泡时', '导管口有连续均匀气泡冒出时', '集气瓶装满水后'],
    answerIndex: 1,
    explanation: '刚开始排出的是装置内的空气，等导管口有连续均匀的气泡再收集。',
  ),
  Question(
    id: 'e1-q3',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '用向上排空气法收集氧气时，怎样验满？',
    options: ['将带火星的木条放在集气瓶口，木条复燃', '将燃着的木条伸入集气瓶底部', '闻气味'],
    answerIndex: 0,
    explanation: '氧气能使带火星的木条复燃，验满要把木条放在瓶口，而不是伸入瓶中。',
  ),
  Question(
    id: 'e1-q4',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '用向上排空气法收集氧气时，导管应伸到集气瓶的哪个位置？',
    options: ['集气瓶底部', '集气瓶中部', '集气瓶口'],
    answerIndex: 0,
    explanation: '氧气的密度比空气略大，导管伸到瓶底，才能把空气从瓶口向上排出。',
  ),
  Question(
    id: 'e1-q5',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '实验室收集氧气常用排水法，主要理由是什么？',
    options: ['氧气不易溶于水', '氧气密度比空气大', '氧气能与水反应'],
    answerIndex: 0,
    explanation: '氧气不易溶于水，也不与水反应，所以可以用排水法收集。',
  ),
  Question(
    id: 'e1-q6',
    knowledgePointId: 'chemistry.g9.v1.u02.k001',
    level: 1,
    prompt: '用排水法收集氧气，实验结束时应先做什么？',
    options: ['先熄灭酒精灯，再把导管移出水面', '先把导管移出水面，再熄灭酒精灯', '两者同时进行'],
    answerIndex: 1,
    explanation: '先把导管移出水面，再熄灭酒精灯，可以防止水倒吸使试管炸裂。',
  ),
];

/// E2 每一步都显示的安全提示（设计稿第 3 节安全红线）。
const String e2SafetyNotice = '注意滴加速度，防止冲出';

final List<Question> e3Questions = [
  Question(
    id: 'e3-q1',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '预测：把带火星的木条伸入一瓶无色气体，木条复燃。该气体最可能是？',
    options: ['氧气', '氮气', '二氧化碳'],
    answerIndex: 0,
    explanation: '能使带火星的木条复燃的气体是氧气。',
  ),
  Question(
    id: 'e3-q2',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '预测：把燃着的木条伸入一瓶氮气中，木条的现象是？',
    options: ['木条熄灭', '木条燃烧更旺', '木条没有变化'],
    answerIndex: 0,
    explanation: '氮气不燃烧也不支持燃烧，燃着的木条会熄灭。',
  ),
  Question(
    id: 'e3-q3',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '预测：把燃着的木条伸入一瓶空气中，木条的现象是？',
    options: ['燃烧更旺', '木条继续燃烧但不如在氧气中剧烈', '立刻变成蓝色火焰'],
    answerIndex: 1,
    explanation: '空气中氧气含量约21%，木条能继续燃烧，但不如在纯氧中剧烈。',
  ),
  Question(
    id: 'e3-q4',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '预测：把燃着的木条伸入一瓶二氧化碳中，木条的现象是？',
    options: ['木条熄灭', '木条燃烧更旺', '木条发出蓝色火焰'],
    answerIndex: 0,
    explanation: '二氧化碳不燃烧也不支持燃烧，燃着的木条会熄灭。',
  ),
  Question(
    id: 'e3-q5',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '检验一瓶无色气体是否为氧气，最合适的操作是？',
    options: ['将带火星的木条伸入瓶中，观察是否复燃', '闻气味', '观察气体颜色'],
    answerIndex: 0,
    explanation: '氧气能使带火星的木条复燃，这是检验氧气的常用方法；氧气没有气味，也没有颜色，不能靠闻或看来判断。',
  ),
  Question(
    id: 'e3-q6',
    knowledgePointId: 'chemistry.g9.v1.u02.k003',
    level: 1,
    prompt: '预测：向一瓶无色气体中伸入带火星的木条，木条没有复燃。这说明什么？',
    options: ['该气体不是氧气，或氧气含量很少', '该气体一定是氧气', '木条已经损坏，与气体无关'],
    answerIndex: 0,
    explanation: '木条不复燃，说明气体中氧气很少或不是氧气；这一步不能确定它是哪种气体。',
  ),
];

/// E4 每一步都显示的安全提示（设计稿第 3 节：铁丝燃烧时瓶底放少量水或细沙；不直视强光）。
const String e4SafetyNotice = '铁丝燃烧时瓶底放少量水或细沙，不直视强光';

final List<Question> e4Questions = [
  Question(
    id: 'e4-q1',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：把红热的木炭伸入盛有氧气的集气瓶中，会看到什么现象？',
    options: ['发出白光，放出热量', '发出蓝紫色火焰', '产生大量白烟'],
    answerIndex: 0,
    explanation: '木炭在氧气中剧烈燃烧，发出白光，放出热量。',
  ),
  Question(
    id: 'e4-q2',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：细铁丝在氧气中剧烈燃烧，火星四射，生成的是什么颜色的固体？',
    options: ['黑色固体', '白色固体', '蓝色固体'],
    answerIndex: 0,
    explanation: '铁丝在氧气中燃烧生成黑色的四氧化三铁。',
  ),
  Question(
    id: 'e4-q3',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：做铁丝在氧气中燃烧的实验时，集气瓶底为什么要放少量水或细沙？',
    options: ['防止高温熔融物溅落，使瓶底炸裂', '吸收反应生成的氧气', '使铁丝更容易点燃'],
    answerIndex: 0,
    explanation: '铁丝燃烧时生成的高温熔融物会溅落，直接落在瓶底可能使瓶底炸裂，所以要先在瓶底放少量水或细沙。',
  ),
  Question(
    id: 'e4-q4',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：把细铁丝放在空气中加热，会出现什么现象？',
    options: ['与在氧气中一样剧烈燃烧', '不能燃烧，只会发红变热', '发出耀眼的白光'],
    answerIndex: 1,
    explanation: '空气中氧气含量约21%，细铁丝不能在空气中燃烧，只会发红变热。',
  ),
  Question(
    id: 'e4-q5',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：木炭在氧气中燃烧后，向集气瓶中加入澄清石灰水并振荡，会看到什么现象？',
    options: ['石灰水变浑浊', '石灰水变成红色', '石灰水没有变化'],
    answerIndex: 0,
    explanation: '木炭燃烧生成的二氧化碳能使澄清石灰水变浑浊，这是检验二氧化碳的方法。',
  ),
  Question(
    id: 'e4-q6',
    knowledgePointId: 'chemistry.g9.v1.u02.k004',
    level: 1,
    prompt: '预测：木炭在氧气中燃烧与在空气中燃烧相比，现象有什么不同？',
    options: ['在氧气中燃烧更剧烈，发出白光', '在空气中发出白光，在氧气中不发光', '两者现象完全相同'],
    answerIndex: 0,
    explanation: '氧气浓度高于空气，木炭在氧气中燃烧更剧烈，并发出白光。',
  ),
];
