// 错题本（MA-46-e，错题回收小关的数据）：按课存本机答错的题号，答对后移出。
// 只含题号，不含个人信息，不改掌握判定、星级、经验；不排名、不扣分。
import 'dart:convert';

import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import '../progress/progress_scope.dart';

/// 纯逻辑：记一次作答结果。答错加入，答对移出；返回新表（不改入参）。
/// [itemId] 是题号（Unit01Item.itemId）。[legacyKpId] 是旧版本按知识点号记的键（MA-203 之前）：
/// 答对这个点的任一题时一并移出旧键，旧数据不丢也不会永远留在错题本里。
Map<String, Set<String>> recordWrongBook(
  Map<String, Set<String>> book,
  String lessonId,
  String itemId,
  bool correct, {
  String? legacyKpId,
}) {
  final next = {
    for (final e in book.entries) e.key: {...e.value},
  };
  final set = next.putIfAbsent(lessonId, () => <String>{});
  if (correct) {
    set.remove(itemId);
    if (legacyKpId != null) set.remove(legacyKpId);
  } else {
    set.add(itemId);
  }
  if (set.isEmpty) next.remove(lessonId);
  return next;
}

/// 错题回收小关的题：按题库顺序取本课仍答错的题，最多 [max] 道（默认一小关 3 题）。
/// [idOf] 取题号；[legacyIdOf] 取旧版按知识点记的键（旧数据兼容：命中旧键的点，取该点的题）。
List<T> recycleItems<T>(
  List<T> lessonItems,
  Set<String> wrongIds,
  String Function(T) idOf, {
  int max = 3,
  String Function(T)? legacyIdOf,
}) => lessonItems
    .where(
      (i) =>
          wrongIds.contains(idOf(i)) ||
          (legacyIdOf != null && wrongIds.contains(legacyIdOf(i))),
    )
    .take(max)
    .toList();

class WrongBookRepository {
  WrongBookRepository(
    this._storage, {
    required this.userId,
    this.scope = const MathProgressScope.legacy(),
  });
  final MathProgressScope scope;
  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => scope.key(userId, 'wrong-book');

  /// 不存在、损坏或出错都返回空表。
  Future<Map<String, Set<String>>> load() async {
    try {
      final raw = await scope.read(_storage, userId, 'wrong-book');
      if (raw == null) return {};
      final m = jsonDecode(raw);
      if (m is! Map || m['version'] != 1 || m['book'] is! Map) return {};
      return {
        for (final e in (m['book'] as Map).entries)
          if (e.key is String && e.value is List)
            e.key as String: {
              for (final v in e.value as List)
                if (v is String) v,
            },
      }..removeWhere((_, v) => v.isEmpty);
    } catch (_) {
      return {};
    }
  }

  Future<bool> save(Map<String, Set<String>> book) async {
    try {
      await _storage.write(
        _key,
        jsonEncode({
          'version': 1,
          'book': {for (final e in book.entries) e.key: e.value.toList()},
        }),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
