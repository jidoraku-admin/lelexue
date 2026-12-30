import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../domain/http_analytics_transport.dart';
import 'analytics_uploader.dart';

/// 用服务地址创建埋点上报端；地址未配置或非法时返回 null（不发任何请求）。
AnalyticsUploader? createAnalyticsUploader({
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null) return null;
  return AnalyticsUploader(
    transport: HttpAnalyticsTransport(baseUrl: u, client: client),
  );
}

/// 应用启动与回到前台时上报本地埋点队列（WBS 20.4，EN-T-101，#949）。
/// [userId] 返回当前学生 id；未登录返回 null，事件继续留在本地。
/// [uploader] 为 null（未配置地址）时什么都不做。上报失败不影响学习流程。
class AnalyticsFlushScope extends StatefulWidget {
  const AnalyticsFlushScope({
    super.key,
    required this.uploader,
    required this.userId,
    required this.child,
  });

  final AnalyticsUploader? uploader;
  final String? Function() userId;
  final Widget child;

  @override
  State<AnalyticsFlushScope> createState() => _AnalyticsFlushScopeState();
}

class _AnalyticsFlushScopeState extends State<AnalyticsFlushScope>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 离开英语（退出登录、换学生）前尽量把本学生的埋点发出去；发不出的留在队列里，随学生收起。
    _flush();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _flush();
  }

  void _flush() {
    final up = widget.uploader;
    if (up == null) return;
    up.flush(widget.userId());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
