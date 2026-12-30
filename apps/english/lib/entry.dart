import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/playtime/playtime_config_source.dart';

import 'data/analytics_startup.dart';
import 'data/english_assets.dart';
import 'data/mastery_sender.dart';
import 'data/progress_pull.dart';
import 'data/progress_pull_scope.dart';
import 'data/progress_sync_scope.dart';
import 'domain/identity_service_config.dart';
import 'domain/screen_time_limit.dart';
import 'domain/screen_time_usage_store.dart';
import 'data/user_scope.dart';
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
  PlaytimeConfigSource? playtimeConfigSource,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
}) {
  // hub 以包依赖引用英语时，资源在 packages/lelexue_english/ 下（见 data/english_assets.dart）。
  return withEnglishAssets(
    EnglishUserScopeGate(
      userId: userId.value,
      child: EnglishSession(
      identity: HubStudentIdentity(userId.value),
      masterySender: createMasterySender(
        sessionToken: sessionToken,
        renewToken: renewToken,
      ),
      // 经 hub 进入时学生 id 已知：启动与回前台时上报本地埋点队列（EN-T-101，#949）。
      child: AnalyticsFlushScope(
        uploader: createAnalyticsUploader(),
        userId: () => userId.value,
        child: MinorModeScope(
          userId: userId.value,
          transport: createMinorStateTransport(sessionToken: sessionToken),
          // 从 hub 进入时也上传进度（契约 9.3）；无令牌只存本地。
          // 进入学科后先从服务端取回进度并合并（EN-T-257，契约 10）；未登录、断网照常进入。
          child: ProgressPullScope(
            client: createProgressPullClient(
              sessionToken: sessionToken,
              renewToken: renewToken,
            ),
            userId: () => userId.value,
            child: ProgressSyncScope(
              uploader: createProgressUploader(
                userId: () => userId.value,
                sessionToken: sessionToken,
                renewToken: renewToken,
              ),
              userId: () => userId.value,
              child: _HubEntry(
                onExit: onExit,
                userId: userId,
                source:
                    playtimeConfigSource ??
                    createPlaytimeConfigSource(sessionToken: sessionToken),
              ),
            ),
          ),
        ),
      ),
      ),
    ),
  );
}

class _HubEntry extends StatelessWidget {
  const _HubEntry({required this.onExit, this.userId, this.source});

  final VoidCallback onExit;
  final UserId? userId;
  final PlaytimeConfigSource? source;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 由本入口接管返回：先通知 hub，再由 hub 移除本路由。
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) onExit();
      },
      child: _ScreenTimeGate(userId: userId, source: source),
    );
  }
}

/// 服务端下发 playtime_limit 时才启用时长提醒（EN-T-093）。
/// 时长数值由后台经共通 [PlaytimeConfigSource] 下发；来源为 null 或未取得配置时不提醒。
class _ScreenTimeGate extends StatefulWidget {
  const _ScreenTimeGate({this.userId, this.source});

  final UserId? userId;
  final PlaytimeConfigSource? source;

  @override
  State<_ScreenTimeGate> createState() => _ScreenTimeGateState();
}

class _ScreenTimeGateState extends State<_ScreenTimeGate> {
  ScreenTimeConfig _config = const ScreenTimeConfig();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = widget.source;
    final u = widget.userId;
    if (s == null || u == null) return;
    final c = await s.load(u);
    if (!mounted) return;
    setState(() => _config = screenTimeConfigFromPlaytime(c));
  }

  @override
  Widget build(BuildContext context) {
    return ScreenTimeScope(
      enabled: MinorModeScope.of(context).playtimeLimitEnforced,
      configProvider: () => _config,
      usageStore: PrefsScreenTimeUsageStore(),
      child: const UnitListPage(),
    );
  }
}
