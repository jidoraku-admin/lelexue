// 约 20 分钟休息提示（决定 0043；MA-11 视觉健康验收）。
// 连续作答满 [restReminderAfter] 后在作答页顶部显示提示，可关闭，但不提供「不再提示」；
// 关闭后重新计时，再满 20 分钟再次提示。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxColors;

const Duration restReminderAfter = Duration(minutes: 20);

const String restReminderText = '视视：已经学了 20 分钟啦，站起来看看远处，让眼睛休息一下吧。';

/// 包住作答内容，到时在顶部显示可关闭的休息提示。
class RestReminderBanner extends StatefulWidget {
  const RestReminderBanner({
    super.key,
    required this.child,
    this.after = restReminderAfter,
  });

  final Widget child;
  final Duration after;

  @override
  State<RestReminderBanner> createState() => _RestReminderBannerState();
}

class _RestReminderBannerState extends State<RestReminderBanner> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer(widget.after, () {
      if (mounted) setState(() => _show = true);
    });
  }

  void _dismiss() {
    setState(() => _show = false);
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_show)
          Material(
            key: const Key('rest-reminder'),
            color: LxColors.explainBg,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      restReminderText,
                      style: TextStyle(color: LxColors.text, fontSize: 16),
                    ),
                  ),
                  LxButton.secondary(
                    key: const Key('rest-dismiss'),
                    label: '知道了',
                    expand: false,
                    onPressed: _dismiss,
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
