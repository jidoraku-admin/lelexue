import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'exam/english_exam_sync.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart' show ProgressStorageHolder;
import 'package:shared/playtime/playtime_config_source.dart';
import 'package:shared/widgets/widgets.dart';

import 'data/analytics_startup.dart';
import 'data/english_assets.dart';
import 'data/english_edition.dart';
import 'data/english_editions.dart';
import 'data/mastery_sender.dart';
import 'data/feedback_backfill.dart';
import 'data/progress_pull.dart';
import 'data/user_scope.dart';
import 'data/progress_pull_scope.dart';
import 'data/progress_sync_scope.dart';
import 'domain/identity_service_config.dart';
import 'domain/screen_time_limit.dart';
import 'domain/screen_time_usage_store.dart';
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
/// 可选 [edition]、[volume] 为 hub 选定的版本与册（契约 S-54-a 2.2）：null、未发布或不存在时回落 editions.json 的缺省册，
/// 不报错、不白屏；进度键按册分开，缺省册沿用旧键。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  PlaytimeConfigSource? playtimeConfigSource,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  String? edition,
  String? volume,
}) {
  // hub 以包依赖引用英语时，资源在 packages/lelexue_english/ 下（见 data/english_assets.dart）。
  return withEnglishAssets(
    EnglishUserScopeGate(
      userId: userId.value,
      child: _VolumeGate(
        edition: edition,
        volume: volume,
        child: EnglishSession(
          identity: HubStudentIdentity(userId.value),
          masterySender: createMasterySender(
            sessionToken: sessionToken,
            renewToken: renewToken,
          ),
          examSyncFor: (spec) => createEnglishExamSync(
            storage: ProgressStorageHolder.current,
            userId: userId,
            bookId: spec.bookId,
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
                child: FeedbackBackfillScope(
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
                          createPlaytimeConfigSource(
                            sessionToken: sessionToken,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 先按 editions.json 选定版本与册（读数据目录的路径都依赖它），再显示学习界面。
class _VolumeGate extends StatefulWidget {
  const _VolumeGate({this.edition, this.volume, required this.child});

  final String? edition;
  final String? volume;
  final Widget child;

  @override
  State<_VolumeGate> createState() => _VolumeGateState();
}

class _VolumeGateState extends State<_VolumeGate> {
  late Future<void> _ready = _select();

  /// 已选定的册正好就是要进的册时不必再等（缺省册、同一册再次进入都是同步显示）。
  bool get _alreadySelected {
    if (!englishVolumeSelected) return false;
    final cur = englishVolume;
    if (widget.edition == null && widget.volume == null) return cur.isDefault;
    return cur.edition == widget.edition && cur.volume == widget.volume;
  }

  Future<void> _select() async {
    await ensureEnglishVolume(edition: widget.edition, volume: widget.volume);
  }

  @override
  void didUpdateWidget(_VolumeGate old) {
    super.didUpdateWidget(old);
    if (old.edition != widget.edition || old.volume != widget.volume) {
      _ready = _select();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_alreadySelected) return widget.child;
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox.expand();
        }
        if (snap.hasError) {
          return const LxEmptyState(message: '英语内容暂时打不开，请稍后再试');
        }
        return widget.child;
      },
    );
  }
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
