// 第二章 声现象 · 应用关「声的利用与噪声控制」题目（原创，共 5 题）。
//
// 设计依据：docs/product/physics.md 第 6.4 节（第 3 节 声的利用、第 4 节 噪声的危害和控制）。
// 情境与选项为原创，不入库教材原文；不写教材中的具体噪声限值数字（未逐页核对前不写入题目）。
// 玩法：本关用选择题（设计稿写作「选择、排序、配对」，首版先做选择，不依赖共通框架第二批）。

class SoundUseQuestion {
  const SoundUseQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<SoundUseQuestion> ch02SoundUseQuestions = [
  SoundUseQuestion(
    '灯灯：夜间飞行的蝙蝠不借助光线，也能判断障碍物的位置。它主要利用了哪种现象？',
    options: ['声音的回声', '光的反射', '声音的音色', '物体的颜色'],
    correctIndex: 0,
  ),
  SoundUseQuestion(
    '灯灯：医生用B超检查身体内部情况，利用的是哪一类声音？',
    options: ['次声', '超声', '噪声', '人能听到的所有声音'],
    correctIndex: 1,
  ),
  SoundUseQuestion(
    '灯灯：一些科学家用仪器监测远处的次声，以便提前了解地震或海啸的动向。次声的特点是什么？',
    options: ['频率高于人耳能听到的范围', '频率低于人耳能听到的范围', '只能在真空中传播', '响度一定很大'],
    correctIndex: 1,
  ),
  SoundUseQuestion(
    '灯灯：声呐能测量海洋的深度，它的基本原理与下列哪一项最接近？',
    options: ['利用声音的回声测出距离', '利用声音的音调判断深浅', '利用声音能穿过真空', '利用光在水中的折射'],
    correctIndex: 0,
  ),
  SoundUseQuestion(
    '灯灯：下列措施中，属于在声源处控制噪声的是哪一项？',
    options: ['在道路两侧种植树木', '在窗户上安装双层隔音玻璃', '禁止在居民区内乱鸣喇叭', '给耳朵戴上防噪耳罩'],
    correctIndex: 2,
  ),
];
