import 'dart:convert';

import 'package:shared/core/core.dart';

import '../content/chemistry_edition.dart';

import 'package:shared/progress/progress_store.dart';

/// 「闯」进度（C-IN-15）：已通关的实验配方课、选过的档位、待回收的错步。
/// 只存本学科，不产生星级与掌握事件（设计第 3、4 节）。
class ChallengeProgress {
  ChallengeProgress({required this.storage, required this.userId});

  final ProgressStorage storage;
  final UserId userId;
  final Set<String> _cleared = {};
  final Map<String, String> _tier = {};
  final Map<String, Set<String>> _wrong = {};

  ProgressKey get _key => ProgressKey(
    subject: SubjectCode.chemistry,
    userId: userId,
    scope: chemistryProgressScope('challenge'),
  );

  bool isCleared(String lessonShortId) => _cleared.contains(lessonShortId);
  String? tierOf(String lessonShortId) => _tier[lessonShortId];
  Set<String> wrongSteps(String lessonShortId) =>
      Set.unmodifiable(_wrong[lessonShortId] ?? const <String>{});
  int get wrongCount => _wrong.values.fold(0, (a, s) => a + s.length);

  Future<void> load() async {
    final raw = await storage.read(_key);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final wrong = <String, Set<String>>{};
      for (final e in (m['wrong'] as Map<String, dynamic>).entries) {
        wrong[e.key] = (e.value as List).cast<String>().toSet();
      }
      _cleared
        ..clear()
        ..addAll((m['cleared'] as List).cast<String>());
      _tier
        ..clear()
        ..addAll((m['tier'] as Map<String, dynamic>).cast<String, String>());
      _wrong
        ..clear()
        ..addAll(wrong);
    } catch (_) {
      // 损坏按空进度处理，新进度产生前不覆盖。
    }
  }

  Future<void> _save() {
    final wrong = <String, List<String>>{};
    for (final e in _wrong.entries) {
      wrong[e.key] = e.value.toList()..sort();
    }
    return storage.write(
      _key,
      jsonEncode({
        'cleared': _cleared.toList()..sort(),
        'tier': _tier,
        'wrong': wrong,
      }),
    );
  }

  Future<void> addWrong(String lessonShortId, String stepId) {
    (_wrong[lessonShortId] ??= {}).add(stepId);
    return _save();
  }

  Future<void> clearWrong(String lessonShortId, Iterable<String> stepIds) {
    _wrong[lessonShortId]?.removeAll(stepIds);
    if (_wrong[lessonShortId]?.isEmpty ?? false) _wrong.remove(lessonShortId);
    return _save();
  }

  Future<void> markCleared(String lessonShortId, String tier) {
    _cleared.add(lessonShortId);
    _tier[lessonShortId] = tier;
    return _save();
  }
}
