// 第一章「机械运动」闯关进度（设计稿 v0.12 §7 闯关、§2.4）。
//
// 规则：P1 → P2 → P3 → P4 依次解锁；四关全部通关后获得「机械运动观测区」徽章。
// 通关口径（#5 开发决定，待总监确认）：本关题目全部作答即通关，不以正确率为门槛。
// 只做内存中的顺序与徽章判定，不持久化。持久化待 #23 身份/存储接口（设计稿 F10）。
const List<String> chapterOneSliceOrder = ['P1', 'P2', 'P3', 'P4'];

const String chapterOneBadgeName = '机械运动观测区';

class ChapterOneProgress {
  const ChapterOneProgress({this.passed = const {}});

  /// 已通关的关卡编号，取值为 [chapterOneSliceOrder] 中的成员。
  final Set<String> passed;

  static int _indexOf(String slice) {
    final i = chapterOneSliceOrder.indexOf(slice);
    if (i < 0) {
      throw ArgumentError.value(
        slice,
        'slice',
        'must be one of $chapterOneSliceOrder',
      );
    }
    return i;
  }

  bool isPassed(String slice) => passed.contains(slice);

  /// 第一关始终可进入；其余关卡需要之前所有关卡都已通关。
  bool isUnlocked(String slice) {
    final i = _indexOf(slice);
    return chapterOneSliceOrder.take(i).every(passed.contains);
  }

  bool get badgeEarned => chapterOneSliceOrder.every(passed.contains);

  ChapterOneProgress markPassed(String slice) {
    _indexOf(slice);
    return ChapterOneProgress(passed: {...passed, slice});
  }
}
