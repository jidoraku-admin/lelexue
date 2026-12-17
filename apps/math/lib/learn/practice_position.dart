// 练习续做位置（MA-46-b，A3）：按「课|步骤」存本机已做到第几题，随时退出不丢进度。
// 只含题号，不含个人信息，不改掌握判定、星级、经验。
import 'dart:convert';

import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import '../progress/progress_scope.dart';

class PracticePositionRepository {
  PracticePositionRepository(
    this._storage, {
    required this.userId,
    this.scope = const MathProgressScope.legacy(),
  });
  final MathProgressScope scope;
  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => scope.key(userId, 'practice-pos');

  /// 不存在、损坏或出错都返回空表。
  Future<Map<String, int>> load() async {
    try {
      final raw = await scope.read(_storage, userId, 'practice-pos');
      if (raw == null) return {};
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != 1 || m['pos'] is! Map) return {};
      return {
        for (final e in (m['pos'] as Map).entries)
          if (e.key is String && e.value is int && (e.value as int) > 0)
            e.key as String: e.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  Future<bool> save(Map<String, int> pos) async {
    try {
      await _storage.write(_key, jsonEncode({'version': 1, 'pos': pos}));
      return true;
    } catch (_) {
      return false;
    }
  }
}
