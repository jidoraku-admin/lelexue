// 课本目录（统编版语文三年级上册）：界面上的单元与课的叫法与课本一致（S-45-z 真人反馈，2026-12-14）。
// 只用课次与课题名称，不含课文原文（0003、0012）。课次与课题与 docs/data/chinese-g3a-unit-chars.json 一致。

/// 一课：课次与课题。
class TextbookLesson {
  const TextbookLesson(this.no, this.title);

  /// 课次（全册连续编号）。
  final int no;

  /// 课题。
  final String title;

  /// 界面叫法，如「第 1 课 大青树下的小学」。
  String get label => '第 $no 课 $title';
}

const _cnNumerals = ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十'];

/// 单元叫法，如「第一单元」。
String chineseUnitLabel(int unit) => unit >= 1 && unit <= _cnNumerals.length
    ? '第${_cnNumerals[unit - 1]}单元'
    : '第 $unit 单元';

/// 各单元的课（课本目录）。
const Map<int, List<TextbookLesson>> chineseTextbookLessons = {
  1: [
    TextbookLesson(1, '大青树下的小学'),
    TextbookLesson(2, '花的学校'),
    TextbookLesson(3, '不懂就要问'),
  ],
  2: [
    TextbookLesson(4, '古诗三首'),
    TextbookLesson(5, '铺满金色巴掌的水泥道'),
    TextbookLesson(6, '秋天的雨'),
    TextbookLesson(7, '听听，秋的声音'),
  ],
  3: [
    TextbookLesson(8, '总也倒不了的老屋'),
    TextbookLesson(9, '犟龟'),
    TextbookLesson(10, '小狗学叫'),
  ],
  4: [
    TextbookLesson(11, '宝葫芦的秘密'),
    TextbookLesson(12, '在牛肚子里旅行'),
    TextbookLesson(13, '一块奶酪'),
  ],
  5: [TextbookLesson(14, '搭船的鸟'), TextbookLesson(15, '金色的草地')],
  6: [
    TextbookLesson(16, '富饶的西沙群岛'),
    TextbookLesson(17, '海滨小城'),
    TextbookLesson(18, '美丽的小兴安岭'),
    TextbookLesson(19, '香港，璀璨的明珠'),
  ],
  7: [
    TextbookLesson(20, '古诗三首'),
    TextbookLesson(21, '大自然的声音'),
    TextbookLesson(22, '读不完的大书'),
  ],
  8: [
    TextbookLesson(23, '司马光'),
    TextbookLesson(24, '一定要争气'),
    TextbookLesson(25, '手术台就是阵地'),
    TextbookLesson(26, '一个粗瓷大碗'),
  ],
};

/// 剧情章的界面标题：第 1–3 章对应第一单元第 1–3 课，第 4–10 章对应第二至第八单元（CH-50）。
String chineseStoryLabel(int chapter) {
  if (chapter >= 1 && chapter <= 3) {
    return '${chineseTextbookLessons[1]![chapter - 1].label} · 剧情';
  }
  return '${chineseUnitLabel(chapter - 2)} · 剧情';
}
