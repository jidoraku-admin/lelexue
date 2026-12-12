import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';

import 'data/analytics_startup.dart';
import 'domain/identity_service_config.dart';
import 'domain/student_identity.dart';
import 'ui/minor_mode_scope.dart';
import 'ui/english_session.dart';
import 'ui/screen_time_scope.dart';
import 'ui/unit_list_page.dart';

/// 统一入口（apps/hub）调用的英语入口（契约第 2 节）。
/// 独立运行的 main.dart 保留。
/// 返回英语单元列表页；[userId] 由 hub 传入，经 [EnglishSession] 提供给子树（WBS 17.6）。
/// 返回（系统返回键或页面返回按钮）时调用 [onExit]，由 hub 回到入口页（契约第 4 节）。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
}) {
  return EnglishSession(
    identity: HubStudentIdentity(userId.value),
    // 经 hub 进入时学生 id 已知：启动与回前台时上报本地埋点队列（EN-T-101，#949）。
    child: AnalyticsFlushScope(
      uploader: createAnalyticsUploader(),
      userId: () => userId.value,
      child: MinorModeScope(
        userId: userId.value,
        transport: createMinorStateTransport(),
        child: _HubEntry(onExit: onExit),
      ),
    ),
  );
}

class _HubEntry extends StatelessWidget {
  const _HubEntry({required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 由本入口接管返回：先通知 hub，再由 hub 移除本路由。
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) onExit();
      },
      child: const _ScreenTimeGate(),
    );
  }
}

/// 服务端下发 playtime_limit 时才启用时长提醒（EN-T-093）。
/// 后台时长配置接口未提供前不传 configProvider：未配置上限则不提醒。
class _ScreenTimeGate extends StatelessWidget {
  const _ScreenTimeGate();

  @override
  Widget build(BuildContext context) {
    return ScreenTimeScope(
      enabled: MinorModeScope.of(context).playtimeLimitEnforced,
      child: const UnitListPage(),
    );
  }
}
