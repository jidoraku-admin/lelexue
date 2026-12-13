import 'package:shared_preferences/shared_preferences.dart';

/// 当天已累计时长的本地存储（EN-T-093）：只存「本地日期 + 秒数」，不上报，
/// 用于重启应用后接着累计，避免重开应用绕过每日上限。
abstract class ScreenTimeUsageStore {
  /// 读取 [day] 当天已累计时长；无记录或日期不同返回 [Duration.zero]。
  Future<Duration> load(DateTime day);

  Future<void> save(DateTime day, Duration total);
}

String _dayKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return '$y-$m-$dd';
}

/// 基于 shared_preferences 的实现。
class PrefsScreenTimeUsageStore implements ScreenTimeUsageStore {
  static const _key = 'english.screen_time_usage';

  @override
  Future<Duration> load(DateTime day) async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return Duration.zero;
    final parts = raw.split('|');
    if (parts.length != 2 || parts[0] != _dayKey(day)) return Duration.zero;
    final secs = int.tryParse(parts[1]);
    if (secs == null || secs < 0) return Duration.zero;
    return Duration(seconds: secs);
  }

  @override
  Future<void> save(DateTime day, Duration total) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, '${_dayKey(day)}|${total.inSeconds}');
  }
}
