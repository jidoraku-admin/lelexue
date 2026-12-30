// 进度键分版本与册（MA-49-e，审计 D9，S-54-a「选一次记住」）。
// 新键：`math.<userId>.<基名>.<版本>.<册>`；旧键 `math.<userId>.<基名>` 不分册，
// 升级前存的进度一律视为人教版三上，只在读取时回落，不删除、不改写旧键。
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

/// 旧键所属的册（升级前只有这一册）。
const String kLegacyProgressEdition =
    'pep'; // edition-contract: legacy 升级前旧键固定属于人教版三上
const String kLegacyProgressVolume = 'g3a'; // edition-contract: legacy

final RegExp _codePattern = RegExp(r'^[a-z0-9]+$');

class MathProgressScope {
  /// 不分册的旧键（未选册时使用，行为与升级前相同）。
  const MathProgressScope.legacy() : edition = null, volume = null;

  MathProgressScope({
    required String this.edition,
    required String this.volume,
  }) {
    if (!_codePattern.hasMatch(edition!) || !_codePattern.hasMatch(volume!)) {
      throw ArgumentError('版本码、册码须为小写字母与数字：$edition/$volume');
    }
  }

  final String? edition;
  final String? volume;

  bool get isLegacy => edition == null;

  /// 本册是否继承旧键里的进度。
  bool get inheritsLegacy =>
      !isLegacy &&
      edition == kLegacyProgressEdition &&
      volume == kLegacyProgressVolume;

  String scopeOf(String base) => isLegacy ? base : '$base.$edition.$volume';

  ProgressKey key(UserId userId, String base) => ProgressKey(
    subject: SubjectCode.math,
    userId: userId,
    scope: scopeOf(base),
  );

  /// 先读本册新键；没有且本册继承旧键时，回落读旧键。
  Future<String?> read(ProgressStorage s, UserId userId, String base) async {
    final raw = await s.read(key(userId, base));
    if (raw != null || !inheritsLegacy) return raw;
    return s.read(
      ProgressKey(subject: SubjectCode.math, userId: userId, scope: base),
    );
  }
}
