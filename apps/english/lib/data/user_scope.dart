import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 英语本地数据按学生隔离（同一台设备换学生登录，进度、复习、徽章、游戏时长等不串）。
///
/// 英语的所有本地键都以 `english.` 开头、不带用户编号（各存储各自读写）。这里不逐个改键，
/// 而是按「当前学生」整体换入换出：
/// - 记录 [activeKey]（当前占用 `english.*` 的学生）；
/// - 换学生时，把现有 `english.*` 整体收进 `englishUser.<旧学生>.<原键>`，再把新学生之前收起的换回；
/// - 旧版（没有 [activeKey]）留下的无编号数据，只迁移给第一个登录的学生，并另留一份
///   `englishLegacy.<原键>` 备份，不删（回滚到旧版时进度还在）。
/// 收起的键不以 `english.` 开头，所以不会被当成当前数据读到，也不会被账号删除的清理漏掉（见 [clearEnglishShelves]）。
const String activeKey = 'englishActiveUser';
const String _shelfPrefix = 'englishUser.';
const String _legacyPrefix = 'englishLegacy.';
const String _legacyOwnerKey = 'englishLegacyOwner';
const String _livePrefix = 'english.';

Future<void>? _running;
String? _doneFor;

/// 让 `english.*` 属于 [userId]；已经是该学生时什么都不做。同时多次调用串行执行。
Future<void> ensureEnglishUser(String userId) {
  final prev = _running ?? Future<void>.value();
  final next = prev.then((_) => _switchTo(userId));
  _running = next.catchError((_) {});
  return next;
}

Future<void> _switchTo(String userId) async {
  if (_doneFor == userId) return;
  final prefs = await SharedPreferences.getInstance();
  final active = prefs.getString(activeKey);
  if (active == userId) {
    _doneFor = userId;
    return;
  }
  final live = prefs.getKeys().where((k) => k.startsWith(_livePrefix)).toList();
  if (active == null) {
    // 旧版留下的数据：留一份备份，再归第一个登录的学生。
    for (final k in live) {
      await _copy(prefs, k, '$_legacyPrefix$k');
    }
    if (live.isNotEmpty) await prefs.setString(_legacyOwnerKey, userId);
  } else {
    // 收起上一个学生的。
    for (final k in live) {
      await _copy(prefs, k, '$_shelfPrefix$active.$k');
      await prefs.remove(k);
    }
    // 换回这个学生之前收起的。
    final mine = '$_shelfPrefix$userId.';
    for (final s in prefs.getKeys().where((k) => k.startsWith(mine)).toList()) {
      await _copy(prefs, s, s.substring(mine.length));
      await prefs.remove(s);
    }
  }
  await prefs.setString(activeKey, userId);
  _doneFor = userId;
}

Future<void> _copy(SharedPreferences p, String from, String to) async {
  final v = p.get(from);
  if (v is String) {
    await p.setString(to, v);
  } else if (v is bool) {
    await p.setBool(to, v);
  } else if (v is int) {
    await p.setInt(to, v);
  } else if (v is double) {
    await p.setDouble(to, v);
  } else if (v is List<String>) {
    await p.setStringList(to, v);
  }
}

/// 账号删除：清掉这名学生在本机的全部英语数据——正在用的 `english.*`（若是他）、他收起的、
/// 以及由他迁移而来的旧版备份。其他学生的不动。
Future<void> wipeEnglishUserData(String studentId) async {
  final prefs = await SharedPreferences.getInstance();
  Future<void> removeWhere(bool Function(String) test) async {
    for (final k in prefs.getKeys().where(test).toList()) {
      await prefs.remove(k);
    }
  }

  if (prefs.getString(activeKey) == studentId) {
    await removeWhere((k) => k.startsWith(_livePrefix));
    await prefs.remove(activeKey);
  }
  await removeWhere((k) => k.startsWith('$_shelfPrefix$studentId.'));
  if (prefs.getString(_legacyOwnerKey) == studentId) {
    await removeWhere((k) => k.startsWith(_legacyPrefix));
    await prefs.remove(_legacyOwnerKey);
  }
  _doneFor = null;
}

/// 测试用：直接标成「已经是这名学生」，入口不再等待读取存储。
void markEnglishUserScopedForTest(String userId) {
  _doneFor = userId;
}

/// 测试用：清掉内存里的「已切换」记录。
void resetEnglishUserScopeForTest() {
  _running = null;
  _doneFor = null;
}

/// 包住英语入口：先让本地数据属于当前学生，再显示内容。读取很快，期间留空白。
class EnglishUserScopeGate extends StatefulWidget {
  const EnglishUserScopeGate({super.key, required this.userId, required this.child});

  final String userId;
  final Widget child;

  @override
  State<EnglishUserScopeGate> createState() => _EnglishUserScopeGateState();
}

class _EnglishUserScopeGateState extends State<EnglishUserScopeGate> {
  late Future<void> _ready = ensureEnglishUser(widget.userId);

  /// 已经是这名学生（同一次运行里再次进入）：不等待，直接显示。
  bool get _already => _doneFor == widget.userId;

  @override
  void didUpdateWidget(EnglishUserScopeGate old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) _ready = ensureEnglishUser(widget.userId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, snap) =>
        _already || snap.connectionState == ConnectionState.done
            ? widget.child
            : const SizedBox.shrink(),
  );
}
