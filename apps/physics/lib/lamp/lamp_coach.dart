// 灯灯关卡接入（PH-107-c，Refs #5 #1497）：状态机 + 占位形象 + 气泡。
// 规则依 docs/product/physics-ch1-storyboard-lamp.md：答错先问再讲、不给答案；
// 点灯灯或停留 20 秒给提示；答对鼓励；动效不打断、气泡可关闭；不阻塞作答。
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../hub_texts.dart';
import 'lamp_mascot.dart';
import 'lamp_state_machine.dart';

/// 关卡向灯灯发事件的入口。
class LampCoachController extends ChangeNotifier {
  LampEvent? event;
  String? text;
  int seq = 0;

  void fire(LampEvent e, {String? text}) {
    event = e;
    this.text = text;
    seq++;
    notifyListeners();
  }
}

/// 答错台词：先问一句，再给一条原理解释，不显示正确答案。
String lampWrongText(String principle) =>
    '${HubTexts.cached?['lampWrongPrompt'] ?? ''}\n$principle';

class LampCoach extends StatefulWidget {
  const LampCoach({
    super.key,
    required this.controller,
    required this.hintText,
    this.conceptOnly = false,
    this.idleTimeout = const Duration(seconds: 20),
  });

  final LampCoachController controller;

  /// 当前题的提示（只写原理或方法，不替学生答题）。
  final String hintText;
  final bool conceptOnly;
  final Duration idleTimeout;

  @override
  State<LampCoach> createState() => _LampCoachState();
}

class _LampCoachState extends State<LampCoach> {
  late final LampStateMachine _m =
      LampStateMachine(conceptOnly: widget.conceptOnly);
  Timer? _motion;
  Timer? _idle;
  String? _bubble;
  int _seen = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onEvent);
    _restartIdle();
  }

  @override
  void didUpdateWidget(LampCoach old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onEvent);
      widget.controller.addListener(_onEvent);
    }
    if (old.hintText != widget.hintText) _restartIdle();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onEvent);
    _motion?.cancel();
    _idle?.cancel();
    super.dispose();
  }

  void _restartIdle() {
    _idle?.cancel();
    _idle = Timer(widget.idleTimeout,
        () => _fire(LampEvent.onIdleTimeout20s, widget.hintText));
  }

  void _onEvent() {
    final c = widget.controller;
    if (c.seq == _seen || c.event == null) return;
    _seen = c.seq;
    _fire(c.event!, c.text);
  }

  void _fire(LampEvent e, String? text) {
    if (!mounted) return;
    final before = _m.state;
    final ignored = widget.conceptOnly && e == LampEvent.onWrong;
    setState(() {
      _m.fire(e);
      if (e == LampEvent.onBubbleClose) {
        _bubble = null;
      } else if (text != null && !ignored) {
        _bubble = text;
      }
    });
    if (e != LampEvent.onBubbleClose) _restartIdle();
    if (before == LampState.idle && _m.state != LampState.idle) _startMotion();
  }

  void _startMotion() {
    _motion?.cancel();
    final s = lampMotionSeconds(_m.state);
    if (s == 0) return;
    _motion = Timer(Duration(seconds: s), () {
      if (!mounted) return;
      setState(_m.motionEnded);
      if (_m.state != LampState.idle) _startMotion();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 点击层与形象分开叠放，避免点击层的后代含 CustomPaint（关卡刻度尺按此查找）。
        Stack(
          children: [
            LampMascot(state: _m.state, size: 64),
            Positioned.fill(
              child: GestureDetector(
                key: const Key('lamp-tap'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _fire(LampEvent.onTap, widget.hintText),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
        if (_bubble != null)
          Expanded(
            child: Card(
              color: const Color(0xFFFFF8EE),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _bubble!,
                        key: const Key('lamp-bubble'),
                        style: const TextStyle(color: Color(0xFF333333)),
                      ),
                    ),
                    InkWell(
                      key: const Key('lamp-bubble-close'),
                      onTap: () => _fire(LampEvent.onBubbleClose, null),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
