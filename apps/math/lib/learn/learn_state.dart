// 学习完成状态（MA-46-b）：按 lessonId 存本机，不改掌握判定、星级、经验，不含个人信息。
import 'dart:convert';

import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import '../progress/progress_scope.dart';

class LearnStateRepository {
  LearnStateRepository(
    this._storage, {
    required this.userId,
    this.scope = const MathProgressScope.legacy(),
  });
  final MathProgressScope scope;
  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => scope.key(userId, 'learned');

  /// 已学完的 lessonId；不存在、损坏或出错都返回空集。
  Future<Set<String>> load() async {
    try {
      final raw = await scope.read(_storage, userId, 'learned');
      if (raw == null) return {};
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != 1 || m['lessons'] is! List) return {};
      return {
        for (final e in m['lessons'] as List)
          if (e is String) e,
      };
    } catch (_) {
      return {};
    }
  }

  Future<bool> save(Set<String> learned) async {
    try {
      await _storage.write(
        _key,
        jsonEncode({'version': 1, 'lessons': learned.toList()..sort()}),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
