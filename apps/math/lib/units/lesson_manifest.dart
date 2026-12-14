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
