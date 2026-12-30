import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import '../content/chemistry_edition.dart';
import 'chemistry_scoring.dart';

/// 化学学科进度读写（C1-10-b）：按 UserId 键存取，依据 docs/architecture/shared/progress-store.md。
///
/// - 键为 `chemistry.<userId>.<scope>`，不同学生互不可见。
/// - 读取内容损坏时按空进度处理，并在用户产生新进度之前不覆盖原值（规则 4）：
///   [load] 不写回，只有后续作答触发 [save] 时才会覆盖。
class ChemistryProgressRepository {
  ChemistryProgressRepository({
    required this.storage,
    required this.userId,
    String? scope,
    // ignore: prefer_initializing_formals
  }) : _scope = scope;

  final ProgressStorage storage;
  final UserId userId;
  final String? _scope;

  /// 缺省册沿用旧键；其他册带版本与册，进度不串用。
  String get scope => _scope ?? chemistryProgressScope('progress');

  ProgressKey get _key =>
      ProgressKey(subject: SubjectCode.chemistry, userId: userId, scope: scope);

  /// 读取并恢复进度到 [scoring]；返回是否恢复了已有进度。无记录或损坏时返回 false。
  Future<bool> load(ChemistryScoring scoring) async {
    final raw = await storage.read(_key);
    if (raw == null) return false;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('not an object');
      }
      scoring.restore(decoded);
      return true;
    } on FormatException {
      return false;
    }
  }

  /// 保存当前进度快照。
  Future<void> save(ChemistryScoring scoring) =>
      storage.write(_key, jsonEncode(scoring.toJson()));
}
