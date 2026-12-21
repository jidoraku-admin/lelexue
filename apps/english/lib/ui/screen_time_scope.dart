import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/screen_time_limit.dart';
import '../domain/screen_time_usage_store.dart';

/// 防沉迷时长提醒的界面接入（WBS 17.8，EN-T-093）。
///
/// - 只在前台、且 [enabled]（服务端下发 playtime_limit）时累计；
/// - 配置由 [configProvider] 提供，后台未配置（null 或未设上限）时不提醒；
/// - 时长只在本地累计，不上报；提醒只显示横幅，不打断学习、不影响分数；
/// - 跨本地日期自动换新累计。
class ScreenTimeScope extends StatefulWidget {
  const ScreenTimeScope({
    super.key,
    required this.child,
    this.enabled = false,
    this.configProvider,
    this.tick = const Duration(seconds: 30),
    this.now = DateTime.now,
    this.usageStore,
  });

  final Widget child;
  final bool enabled;
  final ScreenTimeConfig Function()? configProvider;
  final Duration tick;
  final DateTime Function() now;

  /// 当天累计的本地存储；为 null 时只在内存累计。
  final ScreenTimeUsageStore? usageStore;

  @override
  State<ScreenTimeScope> createState() => _ScreenTimeScopeState();
}

class _ScreenTimeScopeState extends State<ScreenTimeScope>
    with WidgetsBindingObserver {
  late DailyScreenTime _time;
  Timer? _timer;
  bool _foreground = true;
  bool _dismissed = false;
  ScreenTimeStatus _lastStatus = ScreenTimeStatus.ok;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _time = _fresh();
    _restore(_time);
    _start();
  }

  Future<void> _restore(DailyScreenTime t) async {
    final store = widget.usageStore;
    if (store == null) return;
    Duration saved;
    try {
      saved = await store.load(t.day);
    } catch (_) {
      return; // 存储不可用时退回只在内存累计
    }
    if (!mounted || !identical(t, _time)) return;
    setState(() {
      t.add(saved);
      _lastStatus = t.status;
    });
  }

  DailyScreenTime _fresh() {
    final d = widget.now();
    return DailyScreenTime(
      DateTime(d.year, d.month, d.day),
      config: widget.configProvider?.call() ?? const ScreenTimeConfig(),
    );
  }

  void _start() {
    _timer?.cancel();
    if (!widget.enabled) return;
    _timer = Timer.periodic(widget.tick, (_) => _onTick());
  }

  void _onTick() {
    if (!_foreground || !mounted) return;
    if (!isSameDay(_time.day, widget.now())) {
      _time = _fresh();
      _dismissed = false;
    }
    _time.add(widget.tick);
    _persist();
    final cfg = widget.configProvider?.call();
    if (cfg != null) _time.updateConfig(cfg);
    final s = _time.status;
    setState(() {
      if (s != _lastStatus) _dismissed = false;
      _lastStatus = s;
    });
  }

  Future<void> _persist() async {
    try {
      await widget.usageStore?.save(_time.day, _time.total);
    } catch (_) {}
  }

  @override
  void didUpdateWidget(ScreenTimeScope old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled || old.tick != widget.tick) _start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? get _message {
    if (!widget.enabled || _dismissed) return null;
    switch (_time.status) {
      case ScreenTimeStatus.ok:
        return null;
      case ScreenTimeStatus.nearLimit:
        final m = _time.remaining!.inMinutes;
        return '今天快到学习时间上限了，还剩约 $m 分钟，记得休息一下眼睛。';
      case ScreenTimeStatus.overLimit:
        return '今天的学习时间已经到啦，先休息一下，明天再来闯关吧。';
    }
  }

  @override
  Widget build(BuildContext context) {
    final msg = _message;
    if (msg == null) return widget.child;
    return Column(
      children: [
        Material(
          color: const Color(0xFFFFF3CD),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(msg, key: const Key('screenTimeBanner')),
                  ),
                  SizedBox(
                    width: 112,
                    child: LxButton.secondary(
                      key: const Key('screenTimeDismiss'),
                      label: '知道了',
                      onPressed: () => setState(() => _dismissed = true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
