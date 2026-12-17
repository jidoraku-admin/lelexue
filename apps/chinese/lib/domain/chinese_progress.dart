import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import '../data/asset_paths.dart';

/// 语文学习进度（CH-16-a，决定 0031 第 1 条）。
///
/// 进度内容由语文自己定义并序列化；共通只提供 UserId 键与存取接口。
/// 键为 `chinese.<userId>.unit<N>.progress`，不同学生互不可见。
class ChineseProgress {
  const ChineseProgress({this.completedSteps = const {}});

  /// 已完成的玩法步骤编号（如 `match`、`radical`）。取值由 CH-15 规则确定，此处不解释。
  final Set<String> completedSteps;

  static const int version = 1;

  ChineseProgress withStep(String step) =>
      ChineseProgress(completedSteps: {...completedSteps, step});

  String toJson() => jsonEncode({
    'version': version,
    'completedSteps': completedSteps.toList()..sort(),
  });

  /// 无法解析时返回 null，由调用方按空进度处理。
  static ChineseProgress? tryParse(String raw) {
    try {
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != version) return null;
      final steps = m['completedSteps'];
      if (steps is! List || steps.any((e) => e is! String)) return null;
      return ChineseProgress(completedSteps: steps.cast<String>().toSet());
    } catch (_) {
      return null;
    }
  }
}

/// 按 UserId 读写语文进度（CH-69-d：键带版本与册）。
///
/// 新键 `unit<N>.progress` 前加 `<版本>.<册>.`，换册后单元号相同也不串。
/// 缺省册（统编版三年级上册）首次读取时，若新键没有而旧键 `unit<N>.progress` 有，
/// 把旧值迁入新键并保留旧键；其他册不读旧键。
class ChineseProgressRepository {
  ChineseProgressRepository(
    this._storage, {
    required this.userId,
    this.edition = defaultChineseEdition,
    this.volume = defaultChineseVolume,
  });

  final ProgressStorage _storage;
  final UserId userId;
  final String edition;
  final String volume;

  /// 最近一次读取到损坏值时置位。
  bool _corrupt = false;

  bool get _isDefaultVolume =>
      edition == defaultChineseEdition && volume == defaultChineseVolume;

  ProgressKey _scopeKey(String scope) =>
      ProgressKey(subject: SubjectCode.chinese, userId: userId, scope: scope);

  ProgressKey _key(int unit) =>
      _scopeKey('$edition.$volume.unit$unit.progress');

  ProgressKey _legacyKey(int unit) => _scopeKey('unit$unit.progress');

  /// 读取；不存在、损坏或存储出错都返回空进度，不阻塞学习。
  /// 读取只在迁移旧键时写入，不会覆盖已有新值。
  Future<ChineseProgress> load(int unit) async {
    try {
      var raw = await _storage.read(_key(unit));
      if (raw == null && _isDefaultVolume) {
        final old = await _storage.read(_legacyKey(unit));
        if (old != null && ChineseProgress.tryParse(old) != null) {
          raw = old;
          try {
            await _storage.write(_key(unit), old);
          } catch (_) {}
        }
      }
      if (raw == null) {
        _corrupt = false;
        return const ChineseProgress();
      }
      final parsed = ChineseProgress.tryParse(raw);
      _corrupt = parsed == null;
      return parsed ?? const ChineseProgress();
    } catch (_) {
      return const ChineseProgress();
    }
  }

  /// 记录一个完成步骤并写回；返回最新进度。写入失败不抛出。
  /// 只有产生新进度时才覆盖损坏的原值（规范第 3 节第 4 条）。
  Future<ChineseProgress> completeStep(int unit, String step) async {
    final next = (await load(unit)).withStep(step);
    try {
      await _storage.write(_key(unit), next.toJson());
      _corrupt = false;
    } catch (_) {}
    return next;
  }

  /// 最近一次读取是否遇到损坏值。
  bool get hasCorruptValue => _corrupt;
}
