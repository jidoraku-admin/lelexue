import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/progress_pull.dart';

import 'progress_pull.dart';
import 'unit_index.dart';

/// 进入学科后从服务端取回进度并合并到本地（EN-T-257，hub-contract.md 第 10 节）。
///
/// - [client] 为 null 或 [userId] 返回 null 时什么都不做；无令牌、断网、401 等由取回客户端处理，
///   一律保留本地进度，不阻塞进入学科；
/// - 合并有变化时递增 [ProgressRefresh]，单元地图据此重新读取进度；
/// - 对子树暴露取回完成的 Future，进度上传（[ProgressSyncScope]）等它完成后再补传，
///   避免本地旧数据先覆盖服务端的新进度。
class ProgressPullScope extends StatefulWidget {
  const ProgressPullScope({
    super.key,
    required this.client,
    required this.userId,
    required this.child,
    this.unitCodes,
  });

  final ProgressPullClient? client;
  final String? Function() userId;
  final Widget child;

  /// 测试用：指定本科单元代码；默认读单元索引。
  final Future<List<String>> Function()? unitCodes;

  /// 取回（含合并）完成的 Future；没有该作用域或未取回时为已完成。
  static Future<void> doneOf(BuildContext context) {
    final w = context.getInheritedWidgetOfExactType<_PullGate>();
    return w?.done ?? Future<void>.value();
  }

  /// 取回是否成功。失败（断网、401、非 2xx）时为 false：这时不上传，免得本机旧数据盖掉服务端的。
  /// 没有该作用域、没配置取回（本来就不取回）为 true。
  static Future<bool> okOf(BuildContext context) {
    final w = context.getInheritedWidgetOfExactType<_PullGate>();
    return w?.ok ?? Future<bool>.value(true);
  }

  /// 重试取回（先前失败后，回到前台或一局结算时用）。成功返回 true，并已合并服务端进度；
  /// 没有该作用域或没配置取回为 true。同时多次调用共用一次请求。
  static Future<bool> retryOf(BuildContext context) {
    final w = context.getInheritedWidgetOfExactType<_PullGate>();
    return w?.retry() ?? Future<bool>.value(true);
  }

  @override
  State<ProgressPullScope> createState() => _ProgressPullScopeState();
}

class _ProgressPullScopeState extends State<ProgressPullScope> {
  final ValueNotifier<int> _generation = ValueNotifier<int>(0);
  late final Future<bool> _ok = _pull();
  late final Future<void> _done = _ok.then((_) {});

  @override
  void initState() {
    super.initState();
    _done.ignore(); // late final 首次读取时触发一次取回。
  }

  @override
  void dispose() {
    _generation.dispose();
    super.dispose();
  }

  Future<bool>? _retrying;

  Future<bool> _retry() => _retrying ??= _pull().whenComplete(
    () => _retrying = null,
  );

  Future<bool> _pull() async {
    final client = widget.client;
    if (client == null || widget.userId() == null) return true; // 不取回，也就没有盖掉的风险
    try {
      final codes = await (widget.unitCodes ?? _indexCodes)();
      final r = await pullAndMergeProgressChecked(
        client: client,
        unitCodes: codes,
      );
      if (r.changed.isNotEmpty && mounted) _generation.value++;
      return r.ok;
    } catch (_) {
      // 取回失败不影响学习，下次进入再取；这次不上传。
      return false;
    }
  }

  static Future<List<String>> _indexCodes() async => [
    for (final u in await const UnitIndex().load()) u.code,
  ];

  @override
  Widget build(BuildContext context) {
    return _PullGate(
      done: _done,
      ok: _ok,
      retry: _retry,
      child: ProgressRefresh(notifier: _generation, child: widget.child),
    );
  }
}

class _PullGate extends InheritedWidget {
  const _PullGate({
    required this.done,
    required this.ok,
    required this.retry,
    required super.child,
  });

  final Future<void> done;
  final Future<bool> ok;
  final Future<bool> Function() retry;

  @override
  bool updateShouldNotify(_PullGate old) => false;
}

/// 取回合并后的刷新信号：值变化表示本地进度已被服务端进度更新。
class ProgressRefresh extends InheritedNotifier<ValueNotifier<int>> {
  const ProgressRefresh({
    super.key,
    required ValueNotifier<int> super.notifier,
    required super.child,
  });

  /// 读取当前代数并订阅变化；没有取回作用域时返回 0。
  static int generationOf(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<ProgressRefresh>();
    return w?.notifier?.value ?? 0;
  }
}
