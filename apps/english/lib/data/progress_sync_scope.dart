import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../domain/http_analytics_transport.dart';
import 'progress_pull_scope.dart';
import 'progress_store.dart';
import 'progress_sync.dart';
import 'user_scope.dart';
import 'renew_retry.dart';
import 'unit_index.dart';

/// 进度上传路径（服务端接口约定待共通对话确认，见 #3035；未配置地址时不发请求）。
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 用服务地址创建进度上传函数；地址未配置或非法时返回 null。
/// 上传失败（非 2xx、网络异常、超时）抛错，由 [ProgressSync] 保留待同步标记。
ProgressUploader? createProgressUploader({
  required String? Function() userId,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
  String? Function()? sessionToken,
  RenewToken? renewToken,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  final base = u.toString().replaceAll(RegExp(r'/+$'), '');
  final c = client ?? http.Client();
  return (unitCode, json) async {
    final id = userId();
    if (id == null) throw StateError('not logged in');
    // 契约 9.1：无令牌不发请求，保留待同步标记。
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) throw StateError('no session token');
    // 401 后换令牌重发一次（EN-T-714）；仍 401 抛错，保留待同步标记。
    final res = await postWithRenew(
      client: c,
      uri: Uri.parse('$base$progressSyncPath'),
      token: token,
      body: jsonEncode({
        'userId': id,
        'unit': unitCode,
        'progress': jsonDecode(json),
      }),
      renewToken: renewToken,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('sync failed ${res.statusCode}');
    }
  };
}

/// 应用启动与回到前台时，把带「待同步」标记的单元进度补传（WBS 16.2，EN-T-215，#3035）。
/// [uploader] 为 null 或 [userId] 返回 null 时什么都不做，进度留在本地；
/// 失败不影响学习，下次启动或回到前台再试。
class ProgressSyncScope extends StatefulWidget {
  const ProgressSyncScope({
    super.key,
    required this.uploader,
    required this.userId,
    required this.child,
    this.onFlushed,
  });

  final ProgressUploader? uploader;
  final String? Function() userId;
  final Widget child;

  /// 测试用：每轮同步结束后回调仍未同步的单元代码。
  final void Function(List<String> pending)? onFlushed;

  /// 一局玩法结算时立即补传待同步进度（EN-T-682）；没有外层 scope 时什么都不做。
  /// 不等待结果、不抛错，失败时保留待同步标记，下次启动或回到前台再传。
  static void flushNow(BuildContext context) {
    context.getInheritedWidgetOfExactType<_SyncHandle>()?.flush();
  }

  @override
  State<ProgressSyncScope> createState() => _ProgressSyncScopeState();
}

class _SyncHandle extends InheritedWidget {
  const _SyncHandle({required this.flush, required super.child});
  final void Function() flush;

  @override
  bool updateShouldNotify(_SyncHandle old) => false;
}

class _ProgressSyncScopeState extends State<ProgressSyncScope>
    with WidgetsBindingObserver {
  ProgressSync? _sync;
  bool _pullOk = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final up = widget.uploader;
    if (up != null) {
      // 上传前确认存储里当前还是这个学生（换了就不传，免得把别的学生的进度传到这个学生名下）。
      _sync = ProgressSync(
        uploader: (c, j) async {
          final uid = widget.userId();
          if (englishWritesBlocked ||
              (uid != null && !await englishUserStillActive(uid))) {
            throw StateError('student changed');
          }
          await up(c, j);
        },
      );
    }
    // 启动时先等服务端进度取回合并完（EN-T-257），再补传，避免本地旧数据覆盖服务端。
    _flush(before: ProgressPullScope.okOf(context));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _flush();
  }

  Future<void> _flush({Future<bool>? before}) async {
    // 启动补传要等取回；取回失败后本次运行都不上传。
    if (before != null) _pullOk = await before;
    if (!_pullOk) {
      // 取回没成功过：先重试取回（回到前台、一局结算时）；成功并合并后才上传，
      // 免得本机旧数据整份替换服务端另一台设备的进度。网络恢复后进度即补传。
      if (!mounted) return;
      _pullOk = await ProgressPullScope.retryOf(context);
      if (!_pullOk) return;
    }
    final sync = _sync;
    if (sync == null || widget.userId() == null) return;
    try {
      final units = await const UnitIndex().load();
      final pending = await sync.flush([
        for (final u in units) ProgressStore(unitCode: u.code),
      ]);
      widget.onFlushed?.call(pending);
    } catch (_) {
      // 同步失败不影响学习。
    }
  }

  @override
  Widget build(BuildContext context) =>
      _SyncHandle(flush: () => _flush(), child: widget.child);
}
