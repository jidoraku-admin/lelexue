// 课表（MA-43-c，依据 MA-43-a 定稿 apps/math/docs/ma-43-a-lesson-organization-design.md 第 2、7、8 节）。
// 层级：单元 → 课 → 该课掌握步骤。每个知识点恰属一课；题目按所挂知识点筛选，不改知识点编码。
// 标「待核对」的课归属须在教材 PDF 可得时复核，只改本表（本运行环境无 PDF）。

/// 一课。[kps] 为本单元知识点序号（如 `k001`），完整编号为 `math.g3.v1.uNN.kNNN`。
class LessonSpec {
  const LessonSpec({
    required this.unitNo,
    required this.lessonNo,
    required this.name,
    required this.kps,
    this.extension = false,
  });

  final int unitNo;
  final int lessonNo;
  final String name;
  final List<String> kps;

  /// 综合与实践课：只作拓展入口，不卡其后一课的解锁（设计第 7 节）。
  final bool extension;

  /// 完整知识点编号。
  Set<String> get kpIds => {
    for (final k in kps) 'math.g3.v1.u${unitNo.toString().padLeft(2, '0')}.$k',
  };
}

List<String> _r(int from, int to) => [
  for (var i = from; i <= to; i++) 'k${i.toString().padLeft(3, '0')}',
];

/// 7 单元 40 课。
final List<LessonSpec> mathLessonManifest = [
  // 1 观察物体
  LessonSpec(unitNo: 1, lessonNo: 1, name: '观察简单的立体图形', kps: _r(1, 2)),
  LessonSpec(unitNo: 1, lessonNo: 2, name: '根据观测猜测积木形状', kps: _r(3, 5)),
  LessonSpec(unitNo: 1, lessonNo: 3, name: '长方体纸盒的展开', kps: _r(6, 6)),
  // 2 混合运算
  LessonSpec(unitNo: 2, lessonNo: 1, name: '同级运算', kps: _r(1, 1)),
  LessonSpec(unitNo: 2, lessonNo: 2, name: '两级运算', kps: _r(2, 2)),
  LessonSpec(unitNo: 2, lessonNo: 3, name: '含小括号的两级运算', kps: _r(3, 4)),
  LessonSpec(unitNo: 2, lessonNo: 4, name: '解决问题（同级运算）', kps: _r(7, 7)),
  LessonSpec(unitNo: 2, lessonNo: 5, name: '解决问题（两级计算）', kps: _r(8, 8)),
  LessonSpec(
    unitNo: 2,
    lessonNo: 6,
    name: '解决问题（两种思路）',
    kps: [..._r(9, 9), ..._r(11, 11)],
  ),
  LessonSpec(
    unitNo: 2,
    lessonNo: 7,
    name: '整理和复习',
    kps: [..._r(5, 6), ..._r(10, 10)],
  ),
  // 3 毫米、分米和千米
  LessonSpec(unitNo: 3, lessonNo: 1, name: '毫米的认识', kps: _r(1, 1)),
  LessonSpec(unitNo: 3, lessonNo: 2, name: '分米的认识与单位换算', kps: _r(2, 5)),
  LessonSpec(unitNo: 3, lessonNo: 3, name: '千米的认识与单位换算', kps: _r(6, 6)),
  LessonSpec(unitNo: 3, lessonNo: 4, name: '问题解决（估测距离）', kps: _r(7, 7)),
  LessonSpec(unitNo: 3, lessonNo: 5, name: '质量单位（克、千克、吨）', kps: _r(8, 10)),
  LessonSpec(
    unitNo: 3,
    lessonNo: 6,
    name: '综合与实践 曹冲称象的故事',
    kps: _r(11, 11),
    extension: true,
  ),
  // 4 多位数乘一位数
  LessonSpec(unitNo: 4, lessonNo: 1, name: '口算乘法', kps: _r(1, 2)),
  LessonSpec(unitNo: 4, lessonNo: 2, name: '笔算乘法（不进位）', kps: _r(3, 3)),
  LessonSpec(unitNo: 4, lessonNo: 3, name: '笔算乘法（进位）', kps: _r(4, 4)),
  LessonSpec(unitNo: 4, lessonNo: 4, name: '笔算乘法（连续进位）', kps: _r(5, 5)),
  LessonSpec(unitNo: 4, lessonNo: 5, name: '笔算乘法（0 的乘法）', kps: _r(6, 7)),
  LessonSpec(unitNo: 4, lessonNo: 6, name: '乘法估算', kps: _r(8, 8)),
  LessonSpec(unitNo: 4, lessonNo: 7, name: '整理和复习', kps: _r(9, 10)),
  LessonSpec(
    unitNo: 4,
    lessonNo: 8,
    name: '综合与实践 数字编码',
    kps: _r(11, 12),
    extension: true,
  ),
  // 5 线和角
  LessonSpec(unitNo: 5, lessonNo: 1, name: '线段、射线、直线', kps: _r(1, 3)),
  LessonSpec(unitNo: 5, lessonNo: 2, name: '用圆规比较线段长短', kps: _r(4, 4)),
  LessonSpec(unitNo: 5, lessonNo: 3, name: '角的认识', kps: _r(5, 5)),
  LessonSpec(unitNo: 5, lessonNo: 4, name: '直角、锐角、钝角', kps: _r(6, 7)),
  LessonSpec(unitNo: 5, lessonNo: 5, name: '整理和复习', kps: _r(8, 9)),
  // 6 分数的初步认识
  LessonSpec(unitNo: 6, lessonNo: 1, name: '认识几分之一', kps: _r(1, 1)),
  LessonSpec(unitNo: 6, lessonNo: 2, name: '认识几分之几', kps: _r(2, 3)),
  LessonSpec(unitNo: 6, lessonNo: 3, name: '简单的分数大小比较', kps: _r(4, 5)),
  LessonSpec(unitNo: 6, lessonNo: 4, name: '同分母分数的加减法', kps: _r(6, 7)),
  LessonSpec(unitNo: 6, lessonNo: 5, name: '问题解决', kps: _r(8, 8)),
  LessonSpec(unitNo: 6, lessonNo: 6, name: '进一步认识分数', kps: _r(9, 10)),
  // 7 复习与关联（k013 数量关系与应用并入第 1 课，待核对）
  LessonSpec(
    unitNo: 7,
    lessonNo: 1,
    name: '数与运算',
    kps: [..._r(1, 5), ..._r(13, 13)],
  ),
  LessonSpec(unitNo: 7, lessonNo: 2, name: '分数', kps: _r(6, 7)),
  LessonSpec(unitNo: 7, lessonNo: 3, name: '量与计量', kps: _r(8, 9)),
  LessonSpec(unitNo: 7, lessonNo: 4, name: '图形与几何', kps: _r(10, 10)),
  LessonSpec(unitNo: 7, lessonNo: 5, name: '数学广角（搭配、比赛场次）', kps: _r(11, 12)),
];

/// 某单元的全部课（按课序）。
List<LessonSpec> lessonsOfUnit(int unitNo) => [
  for (final l in mathLessonManifest)
    if (l.unitNo == unitNo) l,
];

/// 知识点（完整编号）所属的课；不在课表中返回 null。
LessonSpec? lessonOfKnowledgePoint(String kpId) {
  for (final l in mathLessonManifest) {
    if (l.kpIds.contains(kpId)) return l;
  }
  return null;
}

/// 各课向导开场白（MA-44-a：按课给提示，不再整单元共用一句）。
const Map<String, String> _lessonOpenings = {
  '1-1': '视视：先从一个方块开始，换个位置看看它的样子吧！',
  '1-2': '视视：看到的样子告诉你方块怎么摆，一起来猜猜！',
  '1-3': '视视：想一想，长方体纸盒剪开后会是什么样？',
  '2-1': '视视：只有加减或只有乘除时，从左往右依次算。',
  '2-2': '视视：有乘除也有加减，先算乘除！',
  '2-3': '视视：看到小括号，先算括号里面的！',
  '2-4': '视视：读题找出数量，同级运算一步一步来。',
  '2-5': '视视：先想先算什么，再列算式。',
  '2-6': '视视：同一道题，换个思路也能算对哦！',
  '2-7': '视视：把学过的运算顺序再理一理吧！',
  '3-1': '视视：先从最小的毫米开始吧，1 厘米里藏着 10 个 1 毫米哦！',
  '3-2': '视视：10 个 1 分米是多少？想想相邻单位的进率。',
  '3-3': '视视：千米是量很长的路用的，1 千米 = 1000 米。',
  '3-4': '视视：估一估路有多远，用熟悉的路程来比一比！',
  '3-5': '视视：克、千克、吨，想想哪些东西用哪个单位称。',
  '3-6': '视视：曹冲是怎么称出大象的？一起想办法！',
  '4-1': '视视：先想整十整百数乘一位数，口算也能很快。',
  '4-2': '视视：从个位乘起，每一位分别乘。',
  '4-3': '视视：满十要向前一位进 1，别忘了加上它。',
  '4-4': '视视：进位不止一次，每一位都要记得加进位数。',
  '4-5': '视视：遇到 0 别慌，0 乘任何数都得 0。',
  '4-6': '视视：不用算得很准，估一估大概是多少。',
  '4-7': '视视：把乘法的算法和估算再复习一遍吧！',
  '4-8': '视视：数字也能当编码，一起来找找规律！',
  '5-1': '视视：先来数一数，拉紧的线有几个端点吧！',
  '5-2': '视视：用圆规量一量，比比哪条线段更长。',
  '5-3': '视视：角有一个顶点和两条边，一起来认一认！',
  '5-4': '视视：先和直角比一比，再判断是锐角还是钝角。',
  '5-5': '视视：线和角的知识，一起整理一下吧！',
  '6-1': '视视：把一个月饼平均分成 2 份，每份是它的几分之几呢？',
  '6-2': '视视：平均分成几份，取了几份，就是几分之几。',
  '6-3': '视视：分子相同，分母越大每份越小，比一比！',
  '6-4': '视视：分母相同时，只要把分子加减一下。',
  '6-5': '视视：读懂题目，用分数来解决问题。',
  '6-6': '视视：分数还能表示一部分，再深入认识它！',
  '7-1': '视视：数和运算的本领，一起回顾一下吧！',
  '7-2': '视视：几分之几的分数，再回顾一次。',
  '7-3': '视视：长度和质量的单位，别混淆哦！',
  '7-4': '视视：图形和角的知识，再来想一想。',
  '7-5': '视视：搭配和比赛场次，有序地数就不会漏！',
};

/// 本课向导开场白；课表外返回 null（调用方回退到单元开场白）。
String? lessonGuideOpening(int unitNo, int lessonNo) =>
    _lessonOpenings['$unitNo-$lessonNo'];
