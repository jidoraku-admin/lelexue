// 数学学习进度持久化（MA-12-a，决定 0031 第 1 条）。
// 进度内容由数学定义；共通只提供 UserId 键与存取接口（S-38-b）。
// 只保存经验与已发放集合；等级与岛屿解锁由经验推出，不单独存，避免不一致。
import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_pull.dart';
import 'package:shared/progress/progress_store.dart';

import '../xp/xp_ledger.dart';

class MathProgress {
  const MathProgress({this.xp = 0, this.awarded = const {}});

  final int xp;
  final Set<String> awarded;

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
  MathProgressRepository(this._storage, {required this.userId});

  final ProgressStorage _storage;
  final UserId userId;
  bool _corrupt = false;

  ProgressKey get _key =>
      ProgressKey(subject: SubjectCode.math, userId: userId, scope: 'progress');

  /// 不存在、损坏或存储出错都返回空进度；读取不写入，不覆盖原值。
  Future<MathProgress> load() async {
    try {
      final raw = await _storage.read(_key);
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

/// 本科字段合并规则（hub-contract.md 10.2）：经验取较大值，已发放集合取并集。
const Map<String, MergeKind> mathMergeRules = {
  'xp': MergeKind.maxValue,
  'awarded': MergeKind.union,
};

/// 把服务端快照合并进本地进度（MA-47）；合并结果无法识别时返回本地原样。
MathProgress mergeMathProgress(MathProgress local, ProgressSnapshot remote) {
  final merged = mergeProgress(
    local: jsonDecode(local.toJson()) as Map<String, Object?>,
    remote: remote.progress,
    rules: mathMergeRules,
    remoteUpdatedAt: remote.updatedAt,
  );
  return MathProgress.tryParse(jsonEncode(merged)) ?? local;
}
