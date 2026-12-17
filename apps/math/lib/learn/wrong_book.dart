// 错题本（MA-46-e，错题回收小关的数据）：按课存本机答错的题号，答对后移出。
// 只含题号，不含个人信息，不改掌握判定、星级、经验；不排名、不扣分。
import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

/// 纯逻辑：记一次作答结果。答错加入，答对移出；返回新表（不改入参）。
Map<String, Set<String>> recordWrongBook(
  Map<String, Set<String>> book,
  String lessonId,
  String itemId,
  bool correct,
) {
  final next = {
    for (final e in book.entries) e.key: {...e.value},
  };
  final set = next.putIfAbsent(lessonId, () => <String>{});
  correct ? set.remove(itemId) : set.add(itemId);
  if (set.isEmpty) next.remove(lessonId);
  return next;
}

/// 错题回收小关的题：按题库顺序取本课仍答错的题，最多 [max] 道（默认一小关 3 题）。
List<T> recycleItems<T>(
  List<T> lessonItems,
  Set<String> wrongIds,
  String Function(T) idOf, {
  int max = 3,
}) => lessonItems.where((i) => wrongIds.contains(idOf(i))).take(max).toList();

class WrongBookRepository {
  WrongBookRepository(this._storage, {required this.userId});
  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => ProgressKey(
    subject: SubjectCode.math,
    userId: userId,
    scope: 'wrong-book',
  );

  /// 不存在、损坏或出错都返回空表。
  Future<Map<String, Set<String>>> load() async {
    try {
      final raw = await _storage.read(_key);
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

/// 把题目数据文本筛成只含 [wrongIds] 的题（题号取 knowledgePoints 首项），最多 [max] 道；
/// 没有命中时返回 null。数据结构不合法也返回 null。
String? recycleSource(String source, Set<String> wrongIds, {int max = 3}) {
  try {
    final d = jsonDecode(source);
    if (d is! Map<String, dynamic> || d['items'] is! List) return null;
    final kept = recycleItems<dynamic>(d['items'] as List, wrongIds, (e) {
      final kps = e is Map ? e['knowledgePoints'] : null;
      return kps is List && kps.isNotEmpty ? '${kps.first}' : '';
    }, max: max);
    return kept.isEmpty ? null : jsonEncode({...d, 'items': kept});
  } catch (_) {
    return null;
  }
}
