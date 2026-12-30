/// 五科共用的操作叫法表（操作体验统一）。同一个动作在各科只用同一个词。
library ux_labels;

abstract final class UxLabels {
  static const next = '下一步';
  static const replay = '再来一次';
  static const backToLesson = '回到课';
  static const exit = '退出';
  static const back = '返回';
  static const viewResult = '看结果';
  static const listen = '听';
  static const relisten = '再听一遍';

  /// 课内最后一步且没有下一课时，主按钮文案。
  static const finishBackToLesson = '完成，回到课';

  /// 「练」未解锁的提示：[need] 为还差的说明，默认「先学完再练」。
  static String practiceLocked([String need = '先学完']) => '$need再练';

  /// 「闯」未解锁的提示：[need] 默认「先练」。
  static String challengeLocked([String need = '先练']) => '$need再闯';

  static String nextLesson() => '下一课';

  static String nextActivity(String name) => '下一步：$name';
}
