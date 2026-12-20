// CH-75：生字卡 → 汉字工坊「单字」衔接会话（设计 docs/product/chinese-dictation-and-workshop-bridge-design.md 第 2 节）。
// 拼错不扣分、不限次数；错两次后高亮正确项；不计星、不进课星级。

import 'lesson_learn.dart';

enum BridgeOutcome { correct, wrong }

class WorkshopBridgeSession {
  WorkshopBridgeSession(this.char, this.bridge) {
    if (!bridge.options.contains(char)) {
      throw ArgumentError('候选里必须包含本字：$char');
    }
  }

  final String char;
  final WorkshopBridge bridge;

  int _wrong = 0;
  bool _done = false;

  int get wrongCount => _wrong;
  bool get isDone => _done;

  /// 错两次后高亮正确项。
  bool get highlightAnswer => !_done && _wrong >= 2;

  BridgeOutcome pick(String option) {
    if (option == char) {
      _done = true;
      return BridgeOutcome.correct;
    }
    _wrong++;
    return BridgeOutcome.wrong;
  }
}
