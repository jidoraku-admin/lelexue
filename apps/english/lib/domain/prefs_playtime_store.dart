import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 基于 shared_preferences 的时长配置缓存存储（只存配置本身，不含学习数据）。
class PrefsPlaytimeStore implements PlaytimeStore {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async {
    await (await SharedPreferences.getInstance()).setString(key, value);
  }
}
