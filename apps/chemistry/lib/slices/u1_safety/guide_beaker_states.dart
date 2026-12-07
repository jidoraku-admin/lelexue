import 'package:material_ui/material_ui.dart';

/// 向导烧杯四种状态（占位，决定 0052；规则依据
/// docs/product/chemistry-unit1-animation-scripts.md 第 6 节）。
enum GuideState { idle, hint, cheer, wrong }

/// 输入事件。
enum GuideInput { answerCorrect, answerWrong, idleTimeout, tap, heatTopic }

/// 优先级：wrong ＞ cheer ＞ hint ＞ idle。
int guidePriority(GuideState s) {
  switch (s) {
    case GuideState.wrong:
      return 3;
    case GuideState.cheer:
      return 2;
    case GuideState.hint:
      return 1;
    case GuideState.idle:
      return 0;
  }
}

const Map<GuideState, String> guideExpression = {
  GuideState.idle: '平静',
  GuideState.hint: '提醒',
  GuideState.cheer: '鼓励',
  GuideState.wrong: '平静',
};

const Map<GuideState, List<String>> guideLines = {
  GuideState.idle: [],
  GuideState.hint: ['先想想：这个仪器是做什么用的？', '看看题干里的关键词。', '实验中不直视强光，手不靠近热源。'],
  GuideState.cheer: ['答对了！', '继续保持。', '这个知识点你掌握了。'],
  GuideState.wrong: ['没关系，我们来看看原理：', '再想想，换个角度看。'],
};

/// 状态机（纯逻辑，可测试）。时间由调用方以毫秒传入。
class GuideStateMachine {
  GuideStateMachine({this.debounceMs = 2000});

  final int debounceMs;
  GuideState state = GuideState.idle;
  GuideState? queued;
  bool heat = false;
  bool _wrongOpen = false;
  final Map<GuideState, int> _lastAt = {};

  GuideState _target(GuideInput input) {
    switch (input) {
      case GuideInput.answerWrong:
        return GuideState.wrong;
      case GuideInput.answerCorrect:
        return GuideState.cheer;
      case GuideInput.idleTimeout:
      case GuideInput.tap:
      case GuideInput.heatTopic:
        return GuideState.hint;
    }
  }

  /// 返回处理后的当前状态。
  GuideState send(GuideInput input, int nowMs) {
    final target = _target(input);
    if (input == GuideInput.heatTopic) heat = true;
    // wrong 期间不自动弹 hint
    if (_wrongOpen && target == GuideState.hint) return state;
    final last = _lastAt[target];
    if (last != null && nowMs - last < debounceMs) return state;
    if (state == GuideState.idle ||
        guidePriority(target) > guidePriority(state)) {
      _enter(target, nowMs);
    } else {
      queued = target; // 同级或低级：最多排队 1 个
    }
    return state;
  }

  void _enter(GuideState s, int nowMs) {
    state = s;
    _lastAt[s] = nowMs;
    _wrongOpen = s == GuideState.wrong;
  }

  /// 当前状态播完（或学生点「知道了」），回 idle 或进入排队状态。
  void finish(int nowMs) {
    _wrongOpen = false;
    final q = queued;
    queued = null;
    state = GuideState.idle;
    if (q != null) _enter(q, nowMs);
  }
}

/// 向导烧杯占位 widget：静态色块加文字，无抖动、无闪烁、不用红色；
/// 默认即「减少动效」静态图。
class GuideBeaker extends StatelessWidget {
  const GuideBeaker(
      {super.key, required this.state, this.heat = false, this.explanation});

  final GuideState state;
  final bool heat;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final lines = guideLines[state]!;
    var text = '';
    if (state == GuideState.hint) {
      text = heat ? lines[2] : lines[0];
    } else if (state == GuideState.wrong) {
      text = explanation == null ? lines[1] : '${lines[0]}$explanation';
    } else if (lines.isNotEmpty) {
      text = lines[0];
    }
    return Container(
      color: const Color(0xFFFFF8EE),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const Key('guide-beaker'),
            width: 96,
            height: 96,
            alignment: Alignment.center,
            color: const Color(0xFF5BA4D9),
            child: Text('烧杯·${guideExpression[state]}',
                style: const TextStyle(color: Color(0xFF1A1A1A))),
          ),
          if (state == GuideState.cheer)
            const Text('★ ★ ★', key: Key('guide-stars')),
          if (text.isNotEmpty)
            Text(text,
                key: const Key('guide-bubble'),
                style: const TextStyle(color: Color(0xFF333333), fontSize: 16)),
          if (state == GuideState.hint && heat)
            Container(
              key: const Key('guide-safety'),
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(6),
              color: const Color(0xFFFFE0B2),
              child: const Text('安全提示：仅作示意，请在老师指导下实验',
                  style: TextStyle(color: Color(0xFF333333))),
            ),
        ],
      ),
    );
  }
}
