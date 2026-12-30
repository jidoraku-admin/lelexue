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

  /// 最近一次本机改动的时间；合并时「档位、待回收错步」以改动更晚的一边为准。
  DateTime? _at;

  /// 有变化（本机改动，或合并了别的设备的）后回调，entry 用它上传。
  void Function(Map<String, Object?> snapshot)? onChanged;

  /// 上传用的快照：{version, cleared, tier, wrong, at}。
  Map<String, Object?> snapshot() => {
    'version': 1,
    'cleared': _cleared.toList()..sort(),
    'tier': Map<String, String>.of(_tier),
    'wrong': {
      for (final e in _wrong.entries) e.key: e.value.toList()..sort(),
    },
    if (_at != null) 'at': _at!.toUtc().toIso8601String(),
  };

  /// 并入别的设备的快照：已通关取并集；档位和待回收错步以改动更晚的一边为准
  /// （待回收错步会被「清掉」，取并集会把清掉的又带回来）。格式不对整体放弃。有变化才保存并回调。
  Future<void> mergeRemote(Map<String, Object?> remote) async {
    try {
      final rc = (remote['cleared'] as List? ?? const []).cast<String>();
      final rt = (remote['tier'] as Map? ?? const {}).cast<String, String>();
      final rw = <String, Set<String>>{};
      for (final e in (remote['wrong'] as Map? ?? const {}).entries) {
        rw[e.key as String] = (e.value as List).cast<String>().toSet();
      }
      final rAt = DateTime.tryParse('${remote['at'] ?? ''}');
      final before = jsonEncode(snapshot());
      _cleared.addAll(rc);
      final remoteNewer = rAt != null && (_at == null || rAt.isAfter(_at!));
      if (remoteNewer) {
        _tier
          ..clear()
          ..addAll(rt);
        _wrong
          ..clear()
          ..addAll(rw);
        _at = rAt;
      } else {
        for (final e in rt.entries) {
          _tier.putIfAbsent(e.key, () => e.value);
        }
      }
      // 已通关的课没有待回收的错步在这个口径里仍保留，不额外处理。
      if (jsonEncode(snapshot()) == before) return;
      await _save(touch: false);
      onChanged?.call(snapshot());
    } catch (_) {
      // 格式不对：保留本机。
    }
  }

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
      _at = DateTime.tryParse('${m['at'] ?? ''}');
    } catch (_) {
      // 损坏按空进度处理，新进度产生前不覆盖。
    }
  }

  Future<void> _save({bool touch = true}) {
    if (touch) _at = DateTime.now().toUtc();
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
        if (_at != null) 'at': _at!.toUtc().toIso8601String(),
      }),
    );
  }

  Future<void> addWrong(String lessonShortId, String stepId) {
    (_wrong[lessonShortId] ??= {}).add(stepId);
    return _saveAndNotify();
  }

  Future<void> clearWrong(String lessonShortId, Iterable<String> stepIds) {
    _wrong[lessonShortId]?.removeAll(stepIds);
    if (_wrong[lessonShortId]?.isEmpty ?? false) _wrong.remove(lessonShortId);
    return _saveAndNotify();
  }

  Future<void> markCleared(String lessonShortId, String tier) {
    _cleared.add(lessonShortId);
    _tier[lessonShortId] = tier;
    return _saveAndNotify();
  }

  Future<void> _saveAndNotify() {
    final f = _save();
    onChanged?.call(snapshot());
    return f;
  }
}
