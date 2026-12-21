// 休息提示横幅（PH-206，决定 0043 第 5 条）：页面停留累计满约 20 分钟弹出，可关闭。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../core/common_texts.dart';
import 'rest_reminder.dart';

class RestReminderBanner extends StatefulWidget {
  const RestReminderBanner({super.key, this.tick = const Duration(minutes: 1)});

  /// 计时步长；测试可注入。
  final Duration tick;

  @override
  State<RestReminderBanner> createState() => _RestReminderBannerState();
}

class _RestReminderBannerState extends State<RestReminderBanner> {
  final PhysicsRestReminder _rest = PhysicsRestReminder();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.tick, (_) {
      _rest.addStudyTime(widget.tick);
      if (_rest.shouldShow && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_rest.shouldShow) return const SizedBox.shrink();
    return LxCard(
      key: const Key('rest-reminder'),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Expanded(child: CommonText('restReminder')),
          const SizedBox(width: 8),
          FutureBuilder<String>(
            future: loadCommonText('restReminderDismiss'),
            initialData: CommonText.cached?['restReminderDismiss'] ?? '',
            builder: (context, s) => LxButton.secondary(
              key: const Key('rest-reminder-dismiss'),
              onPressed: () => setState(_rest.dismiss),
              label: s.data ?? '',
              expand: false,
            ),
          ),
        ],
      ),
    );
  }
}
