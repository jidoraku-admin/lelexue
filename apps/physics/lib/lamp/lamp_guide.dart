// 灯灯关卡联动接入（PH-107-c，Refs #5）：把 PH-107-b 的状态机与占位形象接到关卡页。
// 依据 docs/product/physics-ch1-storyboard-lamp.md：答错先问再讲、不显示正确答案；
// 气泡可点击关闭；20 秒无操作自动提示；动效进行中不打断，排队至多 1 个。
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

import 'lamp_mascot.dart';
import 'lamp_state_machine.dart';
import 'lamp_texts.dart';

const lampIdleTimeout = Duration(seconds: 20);

/// 灯灯控制器：持有状态机、气泡文案与计时器；关卡页只调用语义化事件。
class LampController extends ChangeNotifier {
  LampController({
    required this.texts,
    this.conceptOnly = false,
    this.idleTimeout = lampIdleTimeout,
  }) {
    _machine = LampStateMachine(conceptOnly: conceptOnly);
    _restartIdleTimer();
  }

  final LampTexts texts;
  final bool conceptOnly;
  final Duration idleTimeout;
  late final LampStateMachine _machine;
  String? _bubble;
  Timer? _motionTimer;
  Timer? _idleTimer;
  bool _disposed = false;

  LampState get state => _machine.state;
  String? get bubble => _bubble;

  /// 学生点灯灯：给提示（分镜 HINT）。
  void tap(String hint) => _fire(LampEvent.onTap, hint);

  /// 判定正确（分镜 CHEER）。
  void correct([String? text]) =>
      _fire(LampEvent.onCorrect, text ?? texts['correct']);

  /// 关卡通过（分镜 CHEER）。
  void levelPass([String? text]) =>
      _fire(LampEvent.onLevelPass, text ?? texts['levelPass']);

  /// 判定错误：先提问，再给一条原理解释；不显示正确答案。
  void wrong(String? explanation) {
    final text = explanation == null || explanation.isEmpty
        ? texts['askWrong']
        : '${texts['askWrong']}\n$explanation';
    _fire(LampEvent.onWrong, text);
  }

  /// 学生有任何操作：重置 20 秒无操作计时。
  void userActed() => _restartIdleTimer();

  void closeBubble() {
    _bubble = null;
    _motionTimer?.cancel();
    _machine.fire(LampEvent.onBubbleClose);
    _scheduleMotionEnd();
    notifyListeners();
  }

  void _fire(LampEvent e, String text) {
    if (_disposed) return;
    // 概念动画模式不进入答错态：事件忽略，不出气泡。
    if (conceptOnly && e == LampEvent.onWrong) return;
    final before = _machine.state;
    _machine.fire(e);
    _bubble = text; // 气泡留至关闭；连续事件取最新，不叠加
    if (_machine.state != before) _scheduleMotionEnd();
    _restartIdleTimer();
    notifyListeners();
  }

  void _scheduleMotionEnd() {
    _motionTimer?.cancel();
    final secs = lampMotionSeconds(_machine.state);
    if (secs == 0) return;
    _motionTimer = Timer(Duration(seconds: secs), () {
      if (_disposed) return;
      _machine.motionEnded();
      _scheduleMotionEnd();
      notifyListeners();
    });
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(idleTimeout, () {
      if (_disposed) return;
      _fire(LampEvent.onIdleTimeout20s, texts['idleHint']);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _motionTimer?.cancel();
    _idleTimer?.cancel();
    super.dispose();
  }
}

/// 灯灯 + 气泡：气泡深灰字对暖白底，可点击关闭；灯灯本体点击触发提示。
class LampGuide extends StatelessWidget {
  const LampGuide({
    super.key,
    required this.controller,
    required this.hintText,
  });

  final LampController controller;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final bubble = controller.bubble;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GestureDetector(
              key: const Key('lamp-tap'),
              onTap: () => controller.tap(hintText),
              child: LampMascot(state: controller.state, size: 64),
            ),
            const SizedBox(width: 8),
            if (bubble != null)
              Expanded(
                child: GestureDetector(
                  key: const Key('lamp-bubble'),
                  onTap: controller.closeBubble,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: LxColors.explainBg,
                      border: Border.all(color: LxColors.textSecondary),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      controller.texts.fill('bubbleClose', {'bubble': bubble}),
                      style: TextStyle(color: LxColors.text),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
