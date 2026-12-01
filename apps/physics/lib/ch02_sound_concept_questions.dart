// 第二章 声现象 · 概念关「声音的产生与传播」题目（原创，共 5 题）。
//
// 教材依据：人教版八年级上册第二章第 1 节 p.39–p.40（声由振动产生；声音需要介质传播，真空不能传声）。
// 情境与选项为原创，不入库教材原文。设计依据：docs/product/physics.md 第 6.4 节。
// 玩法：本关用选择题（设计稿写作「配对、选择」，首版先做选择）。

class SoundConceptQuestion {
  const SoundConceptQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<SoundConceptQuestion> ch02SoundConceptQuestions = [
  SoundConceptQuestion(
    '灯灯：拨动绷紧的橡皮筋时，它发出了声音。此时橡皮筋在做什么？',
    options: ['停止振动', '在振动', '保持静止', '变成了液体'],
    correctIndex: 1,
  ),
  SoundConceptQuestion(
    '灯灯：把正在响铃的闹钟放进玻璃罩，再逐渐抽出罩内的空气，声音会怎样变化？',
    options: ['越来越响', '音调越来越高', '越来越小，最后听不到', '声音不发生变化'],
    correctIndex: 2,
  ),
  SoundConceptQuestion(
    '灯灯：水中的鱼能感受到岸上的脚步声，这说明声音可以通过哪种物质传播？',
    options: ['真空', '水等液体', '只能通过空气', '只能通过固体'],
    correctIndex: 1,
  ),
  SoundConceptQuestion(
    '灯灯：在太空的真空环境中，两名宇航员无法直接靠声音交谈。主要原因是什么？',
    options: ['太空中没有重力', '真空不能传声', '太空中的声音太小', '宇航员不会说话'],
    correctIndex: 1,
  ),
  SoundConceptQuestion(
    '灯灯：下列关于声音的说法，哪一项是正确的？',
    options: ['声音可以在真空中传播', '声音是由物体振动产生的', '振动停止后，声音还会继续发出', '声音只能在空气中传播'],
    correctIndex: 1,
  ),
];
