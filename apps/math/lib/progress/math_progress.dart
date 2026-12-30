// 数学学习进度持久化（MA-12-a，决定 0031 第 1 条）。
// 进度内容由数学定义；共通只提供 UserId 键与存取接口（S-38-b）。
// 只保存经验与已发放集合；等级与岛屿解锁由经验推出，不单独存，避免不一致。
import 'dart:convert';

import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'progress_scope.dart';

import '../xp/xp_ledger.dart';

/// 「已学/已练/已闯」事实键（`<课>`、`<课>#practice`…）压缩成上传用的短串：每课一条
/// `<课>:<后缀>,<后缀>`，学过本身记作 `L`。进度快照上限 8 KB，不能一条事实一个串。
List<String> encodeLearned(Set<String> ids) {
  final by = <String, Set<String>>{};
  for (final id in ids) {
    final i = id.indexOf('#');
    final lesson = i < 0 ? id : id.substring(0, i);
    by.putIfAbsent(lesson, () => <String>{}).add(i < 0 ? 'L' : id.substring(i + 1));
  }
  final keys = by.keys.toList()..sort();
  return [for (final k in keys) '$k:${(by[k]!.toList()..sort()).join(',')}'];
}

/// [encodeLearned] 的逆运算；格式不对的条目跳过。同一课出现多条时合并。
Set<String> decodeLearned(Iterable<Object?> raw) {
  final out = <String>{};
  for (final e in raw) {
    if (e is! String) continue;
    final i = e.lastIndexOf(':');
    if (i <= 0) continue;
    final lesson = e.substring(0, i);
    for (final f in e.substring(i + 1).split(',')) {
      if (f.isEmpty) continue;
      out.add(f == 'L' ? lesson : '$lesson#$f');
    }
  }
  return out;
}

class MathProgress {
  const MathProgress({
    this.xp = 0,
    this.awarded = const {},
    this.learned = const {},
  });

  final int xp;
  final Set<String> awarded;

  /// 已学/已练/已闯的事实键。只随进度快照上传和取回；本机另存在学习状态里，不写进本机 `toJson`。
  final Set<String> learned;

  static const int version = 1;

  factory MathProgress.fromLedger(XpLedger l) =>
      MathProgress(xp: l.xp, awarded: l.awardedKeys);

  XpLedger toLedger({XpConfig config = const XpConfig()}) =>
      XpLedger.restore(config: config, xp: xp, awarded: awarded);

  String toJson() => jsonEncode({
    'version': version,
    'xp': xp,
    'awarded': awarded.toList()..sort(),
  });

  /// 上传服务端的快照：经验、已发放、已完成记录（压缩）。
  Map<String, Object?> toSnapshot() => {
    'version': version,
    'xp': xp,
    'awarded': awarded.toList()..sort(),
    'learned': encodeLearned(learned),
  };

  /// 无法解析时返回 null，由调用方按空进度处理。
  static MathProgress? tryParse(String raw) {
    try {
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != version) return null;
      final xp = m['xp'];
      final a = m['awarded'];
      if (xp is! int || xp < 0) return null;
      if (a is! List || a.any((e) => e is! String)) return null;
      return MathProgress(xp: xp, awarded: a.cast<String>().toSet());
    } catch (_) {
      return null;
    }
  }
}

/// 按 UserId 读写数学进度，键为 `math.<userId>.progress`。
class MathProgressRepository {
  MathProgressRepository(
    this._storage, {
    required this.userId,
    this.scope = const MathProgressScope.legacy(),
  });
  final MathProgressScope scope;

  final ProgressStorage _storage;
  final UserId userId;
  bool _corrupt = false;

  ProgressKey get _key => scope.key(userId, 'progress');

  /// 不存在、损坏或存储出错都返回空进度；读取不写入，不覆盖原值。
  Future<MathProgress> load() async {
    try {
      final raw = await scope.read(_storage, userId, 'progress');
      if (raw == null) {
        _corrupt = false;
        return const MathProgress();
      }
      final parsed = MathProgress.tryParse(raw);
      _corrupt = parsed == null;
      return parsed ?? const MathProgress();
    } catch (_) {
      return const MathProgress();
    }
  }

  /// 保存账本当前状态；写入失败不抛出，返回是否成功。
  Future<bool> save(XpLedger ledger) async {
    try {
      await _storage.write(_key, MathProgress.fromLedger(ledger).toJson());
      _corrupt = false;
      return true;
    } catch (_) {
      return false;
    }
  }

  bool get hasCorruptValue => _corrupt;
}
