/// 版本、年级、册选择的本地持久化（S-52-c）。
///
/// 键含 userId 与学科；登录后随进度同步由 progress-store 接口承接，不在本类处理。
library;

import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'edition_nav.dart';

class PrefsEditionMemory implements EditionMemory {
  PrefsEditionMemory(this._prefs);

  static const keyPrefix = 'lelexue.edition.';
  final SharedPreferences _prefs;

  @override
  VolumeChoice? read(String userId, String subject) {
    final raw = _prefs.getString('$keyPrefix$userId|$subject');
    if (raw == null) return null;
    try {
      return VolumeChoice.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  void write(String userId, String subject, VolumeChoice choice) {
    _prefs.setString('$keyPrefix$userId|$subject', jsonEncode(choice.toJson()));
  }

  @override
  Future<void> restore(String userId, String subject) async {}
}

/// 选择记忆加进度同步（S-52-c）：写本地的同时按 progress-store 接口写
/// `<subject>.<userId>.edition`，登录后 [restore] 在本地没有记忆时取回，
/// 换设备或重装后不必重选。读始终走本地，进度存储失败不影响导航。
class SyncedEditionMemory implements EditionMemory {
  SyncedEditionMemory(this._local, this._storage);

  static const scope = 'edition';
  final EditionMemory _local;
  final ProgressStorage _storage;

  ProgressKey? _key(String userId, String subject) {
    try {
      return ProgressKey(
        subject: SubjectCode.fromWire(subject),
        userId: UserId(userId),
        scope: scope,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  VolumeChoice? read(String userId, String subject) =>
      _local.read(userId, subject);

  @override
  void write(String userId, String subject, VolumeChoice choice) {
    _local.write(userId, subject, choice);
    final key = _key(userId, subject);
    if (key == null) return;
    _storage.write(key, jsonEncode(choice.toJson())).catchError((_) {});
  }

  @override
  Future<void> restore(String userId, String subject) async {
    if (_local.read(userId, subject) != null) return;
    final key = _key(userId, subject);
    if (key == null) return;
    try {
      final raw = await _storage.read(key);
      if (raw == null) return;
      final choice = VolumeChoice.fromJson(jsonDecode(raw));
      if (choice != null) _local.write(userId, subject, choice);
    } catch (_) {
      // 取回失败或数据损坏：当作没有记忆。
    }
  }
}
