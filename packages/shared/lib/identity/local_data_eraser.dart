import 'package:shared_preferences/shared_preferences.dart';

import '../core/user_id.dart';
import '../progress/persistent_progress_storage.dart';
import '../progress/progress_store.dart';

/// 账号数据被删除后清除本机数据（S-74-b「下次登录清除」）。
///
/// 范围对照 docs/architecture/shared/data-inventory.md 第 2 节：
/// - `lelexue.progress.<科目>.<用户编号>.<范围>`：该用户的全部学科进度；
/// - `lelexue.edition.<用户>|<科目>`：教材版本选择；
/// - 不按用户分键但含个人信息的待上传队列（反馈、埋点）。
/// 只删该用户的键，同机其他账号的数据不动；会话令牌由登录状态自己清除。
class LocalDataEraser {
  const LocalDataEraser(this._prefs);

  final SharedPreferences _prefs;

  static const editionKeyPrefix = 'lelexue.edition.';

  /// 不按用户分键、含个人信息的本地键（见清单第 2 节）。
  static const sharedQueueKeys = ['english.feedback.queue', 'english.analytics.pending'];

  /// 返回删除的键数。幂等：没有可删的键时返回 0。
  Future<int> eraseUser(UserId userId) async {
    final encoded = ProgressKey.encodeUserId(userId);
    final editionPrefix = '$editionKeyPrefix${userId.value}|';
    var removed = 0;
    for (final key in _prefs.getKeys().toList()) {
      final isProgress = key.startsWith(PersistentProgressStorage.keyPrefix) &&
          _progressUserSegment(key) == encoded;
      if (isProgress || key.startsWith(editionPrefix)) {
        if (await _prefs.remove(key)) removed++;
      }
    }
    for (final key in sharedQueueKeys) {
      if (_prefs.containsKey(key) && await _prefs.remove(key)) removed++;
    }
    return removed;
  }

  /// 键为 `lelexue.progress.<科目>.<用户编号>.<范围>`；用户编号已把 `.` 编码掉，按点分段取第 2 段。
  static String? _progressUserSegment(String key) {
    final rest = key.substring(PersistentProgressStorage.keyPrefix.length).split('.');
    return rest.length >= 3 ? rest[1] : null;
  }
}
