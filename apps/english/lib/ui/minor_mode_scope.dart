import 'package:material_ui/material_ui.dart';

import '../domain/minor_mode.dart';

/// 未成年人模式作用域（WBS 17.7，英语-112，#907）：
/// 进入时读取服务端状态，把 [MinorModePolicy] 提供给子树。
/// 读取前与读取失败都按未成年人处理（identity.md §11.2）；读取中不阻塞界面。
class MinorModeScope extends StatefulWidget {
  const MinorModeScope({
    super.key,
    required this.userId,
    required this.transport,
    required this.child,
  });

  final String userId;

  /// 为 null（服务地址未配置）时直接按未成年人处理，不发请求。
  final MinorStateTransport? transport;
  final Widget child;

  /// 子树读取当前策略；没有作用域时按未成年人处理。
  static MinorModePolicy of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_MinorModeInherited>()
          ?.policy ??
      MinorModePolicy(MinorState.assumeMinor());

  @override
  State<MinorModeScope> createState() => _MinorModeScopeState();
}

class _MinorModeScopeState extends State<MinorModeScope> {
  MinorModePolicy _policy = MinorModePolicy(MinorState.assumeMinor());

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MinorModeScope old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) {
      _policy = MinorModePolicy(MinorState.assumeMinor());
      _load();
    }
  }

  Future<void> _load() async {
    final t = widget.transport;
    if (t == null) return;
    final id = widget.userId;
    final s = await loadMinorState(t, id);
    if (!mounted || id != widget.userId) return;
    setState(() => _policy = MinorModePolicy(s));
  }

  @override
  Widget build(BuildContext context) =>
      _MinorModeInherited(policy: _policy, child: widget.child);
}

class _MinorModeInherited extends InheritedWidget {
  const _MinorModeInherited({required this.policy, required super.child});
  final MinorModePolicy policy;

  @override
  bool updateShouldNotify(_MinorModeInherited old) =>
      old.policy.state.minor != policy.state.minor ||
      old.policy.state.restrictionCodes.join(',') !=
          policy.state.restrictionCodes.join(',');
}
