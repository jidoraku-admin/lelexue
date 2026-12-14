// 课表（MA-43-c，设计见 docs/ma-43-a-lesson-organization-design.md 第 2、7、8 节）。
// 层级：单元 → 课 → 该课的掌握步骤。课挂若干知识点（kNNN），题目按知识点筛选，不改题库编码。
// 标「待核对」的归属须在教材 PDF 可得时复核，只改本表，不影响口径。

/// 搭建类步骤（对应已有练习页）。观察选择、应用题由题库数据决定，不在此列。
enum BuildStep { build, occlusion, length, angle, fraction }

String buildStepName(BuildStep s) => switch (s) {
  BuildStep.build => '方块搭建',
  BuildStep.occlusion => '找出被挡住的方块',
  BuildStep.length => '条块搭长度',
  BuildStep.angle => '角卡拼搭',
  BuildStep.fraction => '分块拼分数',
};

class LessonSpec {
  const LessonSpec(
    this.unitNo,
    this.no,
    this.name,
    this.kps, {
    this.buildSteps = const [],
    this.extension = false,
  });

  final int unitNo;

  /// 课序（单元内从 1 起）。
  final int no;
  final String name;

  /// 挂的知识点短码（如 k001）。
  final List<String> kps;
  final List<BuildStep> buildSteps;

  /// 综合与实践等拓展课：不卡其后一课的解锁（设计第 7 节）。
  final bool extension;

  String get id => 'u${unitNo.toString().padLeft(2, '0')}.l$no';
}

List<String> _k(int from, int to) => [
  for (var i = from; i <= to; i++) 'k${i.toString().padLeft(3, '0')}',
];

final List<LessonSpec> mathLessons = [
  // 1 观察物体
  LessonSpec(1, 1, '观察简单的立体图形', _k(1, 2)),
  LessonSpec(
    1,
    2,
    '根据观测猜测积木形状',
    _k(3, 5),
    buildSteps: const [BuildStep.build, BuildStep.occlusion],
  ),
  LessonSpec(1, 3, '长方体纸盒的展开', _k(6, 6), buildSteps: const [BuildStep.build]),
  // 2 混合运算
  LessonSpec(2, 1, '同级运算', _k(1, 1)),
  LessonSpec(2, 2, '两级运算', _k(2, 2)),
  LessonSpec(2, 3, '含小括号的两级运算', _k(3, 4)),
  LessonSpec(2, 4, '解决问题（同级运算）', _k(7, 7)),
  LessonSpec(2, 5, '解决问题（两级计算）', _k(8, 8)),
  LessonSpec(2, 6, '解决问题（两种思路）', ['k009', 'k011']),
  LessonSpec(2, 7, '整理和复习', ['k005', 'k006', 'k010']),
  // 3 毫米、分米和千米
  LessonSpec(3, 1, '毫米的认识', _k(1, 1)),
  LessonSpec(
    3,
    2,
    '分米的认识与单位换算',
    _k(2, 5),
    buildSteps: const [BuildStep.length],
  ),
  LessonSpec(3, 3, '千米的认识与单位换算', _k(6, 6)),
  LessonSpec(3, 4, '问题解决（估测距离）', _k(7, 7)),
  LessonSpec(3, 5, '质量单位（克、千克、吨）', _k(8, 10)),
  // 曹冲称象：新知识点 k011 由 MA-43-b 补题，题到位前课页显示「题目补充中」。
  LessonSpec(3, 6, '综合与实践：曹冲称象的故事', _k(11, 11), extension: true),
  // 4 多位数乘一位数
  LessonSpec(4, 1, '口算乘法', _k(1, 2)),
  LessonSpec(4, 2, '笔算乘法（不进位）', _k(3, 3)),
  LessonSpec(4, 3, '笔算乘法（进位）', _k(4, 4)),
  LessonSpec(4, 4, '笔算乘法（连续进位）', _k(5, 5)),
  LessonSpec(4, 5, '笔算乘法（0 的乘法）', _k(6, 7)),
  LessonSpec(4, 6, '乘法估算', _k(8, 8)),
  LessonSpec(4, 7, '整理和复习', _k(9, 10)),
  LessonSpec(4, 8, '综合与实践：数字编码', _k(11, 12), extension: true),
  // 5 线和角
  LessonSpec(5, 1, '线段、射线、直线', _k(1, 3)),
  LessonSpec(5, 2, '用圆规比较线段长短', _k(4, 4)),
  LessonSpec(5, 3, '角的认识', _k(5, 5), buildSteps: const [BuildStep.angle]),
  LessonSpec(5, 4, '直角、锐角、钝角', _k(6, 7), buildSteps: const [BuildStep.angle]),
  LessonSpec(5, 5, '整理和复习', _k(8, 9)),
  // 6 分数的初步认识
  LessonSpec(6, 1, '认识几分之一', _k(1, 1), buildSteps: const [BuildStep.fraction]),
  LessonSpec(6, 2, '认识几分之几', _k(2, 3), buildSteps: const [BuildStep.fraction]),
  LessonSpec(
    6,
    3,
    '简单的分数大小比较',
    _k(4, 5),
    buildSteps: const [BuildStep.fraction],
  ),
  LessonSpec(
    6,
    4,
    '同分母分数的加减法',
    _k(6, 7),
    buildSteps: const [BuildStep.fraction],
  ),
  LessonSpec(6, 5, '问题解决', _k(8, 8)),
  LessonSpec(6, 6, '进一步认识分数', _k(9, 10)),
  // 7 复习与关联（k013 综合应用题并入第 1 课，课表待 PDF 核对）
  LessonSpec(7, 1, '数与运算', [..._k(1, 5), 'k013']),
  LessonSpec(7, 2, '分数', _k(6, 7)),
  LessonSpec(7, 3, '量与计量', _k(8, 9)),
  LessonSpec(7, 4, '图形与几何', _k(10, 10)),
  LessonSpec(7, 5, '数学广角（搭配、比赛场次）', _k(11, 12)),
];

/// 某单元的课（按课序）。
List<LessonSpec> lessonsOfUnit(int unitNo) => [
  for (final l in mathLessons)
    if (l.unitNo == unitNo) l,
];

/// 题目所属知识点短码（取完整编码最后一段）。
String kpShort(String fullId) => fullId.split('.').last;

/// 课的完整知识点编码集合，如 math.g3.v1.u02.k001。
Set<String> lessonKpIds(LessonSpec l) {
  final u = l.unitNo.toString().padLeft(2, '0');
  return {for (final k in l.kps) 'math.g3.v1.u$u.$k'};
}

/// 课星级（0–3），由已有的按知识点发放记录（`知识点|级别`）推出，故旧进度自动兼容。
/// 1★＝本课全部知识点达 1★；2★＝全部达 2★；3★＝全部达 3★。
int lessonStars(LessonSpec l, Set<String> awarded) {
  final ids = lessonKpIds(l);
  var stars = 0;
  for (final lv in [1, 2, 3]) {
    if (ids.every((id) => awarded.contains('$id|$lv'))) {
      stars = lv;
    } else {
      break;
    }
  }
  return stars;
}

/// 课是否开放：第 1 课恒开；其后须上一非拓展课 ≥1★；`unlockAll` 时全开。
bool lessonUnlocked(
  LessonSpec l,
  Set<String> awarded, {
  required bool unlockAll,
}) {
  if (unlockAll || l.no == 1) return true;
  final prev = lessonsOfUnit(l.unitNo)
      .where((x) => x.no < l.no && !x.extension)
      .toList();
  if (prev.isEmpty) return true;
  return lessonStars(prev.last, awarded) >= 1;
}
