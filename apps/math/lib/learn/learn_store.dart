// 学习完成状态（MA-46-b）：本机存储，按 lessonId；不动掌握判定、星级、经验。
import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

class LearnStore {
  LearnStore(this._storage, this._userId);
  final ProgressStorage _storage;
  final UserId _userId;
  final Set<String> _done = {};

  ProgressKey get _key =>
      ProgressKey(subject: SubjectCode.math, userId: _userId, scope: 'learn');

  Set<String> get done => _done;
  bool isDone(String lessonId) => _done.contains(lessonId);

  Future<void> load() async {
    try {
      final raw = await _storage.read(_key);
      if (raw == null) return;
      final d = jsonDecode(raw);
      if (d is Map && d['done'] is List) {
        _done.addAll([for (final e in d['done'] as List) e.toString()]);
      }
    } catch (_) {}
  }

  Future<void> markDone(String lessonId) async {
    if (!_done.add(lessonId)) return;
    await _storage.write(_key, jsonEncode({'done': _done.toList()..sort()}));
  }
}
