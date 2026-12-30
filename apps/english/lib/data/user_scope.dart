import 'dart:async';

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

/// 还没写完的本地保存（[trackEnglishWrite] 登记）；换学生前先等它们写完，不会落进新学生名下。
final Set<Future<void>> _pendingWrites = {};

/// 登记一次本地保存。
Future<void> trackEnglishWrite(Future<void> f) {
  _pendingWrites.add(f);
  f.whenComplete(() => _pendingWrites.remove(f)).ignore();
  return f;
}

/// 这个标签页发现登录的学生被别处换掉了（同一浏览器另一个标签页登了别人）：停止保存和上传。
bool englishWritesBlocked = false;

/// 存储里当前占用英语数据的还是 [userId] 吗（重新读一遍存储，另一个标签页的改动能看到）。
/// 没有记录（旧版数据或还没换过）算是。
Future<bool> englishUserStillActive(String userId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final a = prefs.getString(activeKey);
  return a == null || a == userId;
}

Future<void>? _running;
String? _doneFor;

/// 让 `english.*` 属于 [userId]；已经是该学生时什么都不做。同时多次调用串行执行。
Future<void> ensureEnglishUser(String userId) {
  final prev = _running ?? Future<void>.value();
  final next = prev.then((_) => _switchTo(userId));
  _running = next.catchError((_) {});
  return next;
}

const String _swapKey = 'englishSwap'; // 「旧学生|新学生|阶段」：换到一半被关掉时，下次打开接着做完

Future<void> _switchTo(String userId) async {
  // 换之前，先等这个学生还在路上的保存写完（不会落进新学生名下）。
  await Future.wait(List.of(_pendingWrites));
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload(); // 另一个标签页可能刚换过
  // 上次换到一半（页面被关掉或刷新）：先按记号接着做完，再按这次要的学生处理。
  await _resumeInterrupted(prefs);
  if (_doneFor == userId) return;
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
    await prefs.setString(activeKey, userId);
  } else {
    await _swap(prefs, active, userId, 1);
  }
  _doneFor = userId;
}

/// 换学生分三个阶段，每个阶段都能重复做、做一半也不丢：
/// 1 把现有 `english.*` 复制到旧学生的收纳里（现有的原样不动）；
/// 2 删掉现有 `english.*`；
/// 3 把新学生之前收起的换回来（复制后删收纳），写下新的当前学生。
/// 阶段写在 [_swapKey] 里，每进入一个阶段先写，中途中断后由 [_resumeInterrupted] 接着做。
Future<void> _swap(SharedPreferences prefs, String from, String to, int phase) async {
  if (phase <= 1) {
    await prefs.setString(_swapKey, '$from|$to|1');
    for (final k in prefs.getKeys().where((k) => k.startsWith(_livePrefix)).toList()) {
      await _copy(prefs, k, '$_shelfPrefix$from.$k');
    }
  }
  if (phase <= 2) {
    await prefs.setString(_swapKey, '$from|$to|2');
    for (final k in prefs.getKeys().where((k) => k.startsWith(_livePrefix)).toList()) {
      await prefs.remove(k);
    }
  }
  await prefs.setString(_swapKey, '$from|$to|3');
  final mine = '$_shelfPrefix$to.';
  for (final sk in prefs.getKeys().where((k) => k.startsWith(mine)).toList()) {
    await _copy(prefs, sk, sk.substring(mine.length));
    await prefs.remove(sk);
  }
  await prefs.setString(activeKey, to);
  await prefs.remove(_swapKey);
}

Future<void> _resumeInterrupted(SharedPreferences prefs) async {
  final m = prefs.getString(_swapKey);
  if (m == null) return;
  final p = m.split('|');
  if (p.length != 3) {
    await prefs.remove(_swapKey);
    return;
  }
  await _swap(prefs, p[0], p[1], int.tryParse(p[2]) ?? 1);
  _doneFor = null;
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
  await prefs.remove(_swapKey);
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
  englishWritesBlocked = false;
  _pendingWrites.clear();
}

/// 包住英语入口：先让本地数据属于当前学生，再显示内容。读取很快，期间留空白。
class EnglishUserScopeGate extends StatefulWidget {
  const EnglishUserScopeGate({super.key, required this.userId, required this.child});

  final String userId;
  final Widget child;

  @override
  State<EnglishUserScopeGate> createState() => _EnglishUserScopeGateState();
}

class _EnglishUserScopeGateState extends State<EnglishUserScopeGate>
    with WidgetsBindingObserver {
  late Future<void> _ready = ensureEnglishUser(widget.userId);
  Timer? _timer;
  bool _stale = false;

  /// 已经是这名学生（同一次运行里再次进入）：不等待，直接显示。
  bool get _already => _doneFor == widget.userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 同一浏览器另一个标签页登了别的学生：这边发现后停止保存并提示刷新。
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_stale || !_already) return;
    final ok = await englishUserStillActive(widget.userId);
    if (!ok && mounted) {
      englishWritesBlocked = true;
      setState(() => _stale = true);
    }
  }

  @override
  void didUpdateWidget(EnglishUserScopeGate old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) {
      _stale = false;
      englishWritesBlocked = false;
      _ready = ensureEnglishUser(widget.userId);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, snap) {
      if (!(_already || snap.connectionState == ConnectionState.done)) {
        return const SizedBox.shrink();
      }
      if (_stale) {
        return const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Text(
              '这台设备上登录的学生已经换了，请刷新页面后再继续（这个页面不再保存进度）',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return widget.child;
    },
  );
}
