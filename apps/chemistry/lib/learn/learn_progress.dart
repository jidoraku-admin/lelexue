import 'dart:convert';

import 'package:shared/core/core.dart';

import '../content/chemistry_edition.dart';

import 'package:shared/progress/progress_store.dart';

/// 学习关进度（C-IN-12）：学完的课（即知识卡册里的要点卡）与上次看到的屏，随时可停不丢进度。
/// 学习关本身不计星、不产生掌握事件（设计第 3 节）。
class LearnProgress {
  LearnProgress({required this.storage, required this.userId});

  final ProgressStorage storage;
  final UserId userId;
  final Set<String> _learned = {};
  final Map<String, int> _position = {};

  ProgressKey get _key => ProgressKey(
    subject: SubjectCode.chemistry,
    userId: userId,
    scope: chemistryProgressScope('learn'),
  );

  /// 学完的课有变化（本机学完，或合并了别的设备的）后回调，entry 用它上传。
  void Function(Set<String> learned)? onLearnedChanged;

  /// 并入别的设备上学完的课；有新增才保存并回调。
  Future<void> mergeLearned(Set<String> remote) async {
    final add = remote.difference(_learned);
    if (add.isEmpty) return;
    _learned.addAll(add);
    for (final id in add) {
      _position.remove(id);
    }
    await _save();
    onLearnedChanged?.call(learnedLessons);
  }

  Set<String> get learnedLessons => Set.unmodifiable(_learned);
  bool isLearned(String lessonShortId) => _learned.contains(lessonShortId);
  int positionOf(String lessonShortId) => _position[lessonShortId] ?? 0;

  Future<void> load() async {
    final raw = await storage.read(_key);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      _learned
        ..clear()
        ..addAll((m['learned'] as List).cast<String>());
      _position
        ..clear()
        ..addAll((m['position'] as Map<String, dynamic>).cast<String, int>());
    } catch (_) {
      // 损坏按空进度处理，新进度产生前不覆盖。
    }
  }

  Future<void> _save() => storage.write(
    _key,
    jsonEncode({'learned': _learned.toList()..sort(), 'position': _position}),
  );

  Future<void> savePosition(String lessonShortId, int screen) {
    _position[lessonShortId] = screen;
    return _save();
  }

  Future<void> markLearned(String lessonShortId) {
    _learned.add(lessonShortId);
    _position.remove(lessonShortId);
    final f = _save();
    onLearnedChanged?.call(learnedLessons);
    return f;
  }
}
