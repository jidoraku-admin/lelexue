import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'user_scope.dart';

import '../domain/progress.dart';
import 'english_edition.dart';

/// 进度的本地存储（Web 使用 localStorage，移动端使用系统存储）。
///
/// 本地先存（WBS 16.1）：
/// - 每次保存前，把上一版完好的数据另存为备份；
/// - 主数据损坏（无法解析）时回退到备份，备份也坏才返回空进度，不抛错；
/// - 每次保存后置「待同步」标记，供 16.2 恢复联网后的重试队列使用。
class ProgressStore {
  const ProgressStore({required this.unitCode});

  /// 单元代码，例如 "Unit 1"。每个单元的进度独立保存。
  final String unitCode;

  /// 缺省册沿用旧键 `english.unit1.progress`（旧进度照常可读，不迁移不清空）；
  /// 其他册加 `<版本>.<册>.` 前缀，与缺省册的同名单元互不串用。
  String get key =>
      'english.${englishProgressScope()}${unitCode.replaceAll(' ', '').toLowerCase()}.progress';
  String get backupKey => '$key.backup';
  String get dirtyKey => '$key.dirty';

  Future<Progress> load() async {
    final prefs = await SharedPreferences.getInstance();
    return _parse(prefs.getString(key)) ??
        _parse(prefs.getString(backupKey)) ??
        Progress();
  }

  Progress? _parse(String? raw) {
    if (raw == null) return null;
    try {
      return Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Progress progress) => saveMerged(progress);

  /// 保存；[pendingSync] 为 false 时清除待同步标记（服务端取回合并后与服务端一致，EN-T-257）。
  Future<void> saveMerged(Progress progress, {bool pendingSync = true}) {
    // 这个标签页的学生已被别处换掉：不再保存；换学生前会等在路上的保存写完。
    if (englishWritesBlocked) return Future<void>.value();
    return trackEnglishWrite(_saveMerged(progress, pendingSync));
  }

  Future<void> _saveMerged(Progress progress, bool pendingSync) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString(key);
    if (current != null && _parse(current) != null) {
      await prefs.setString(backupKey, current);
    }
    await prefs.setString(key, jsonEncode(progress.toJson()));
    if (pendingSync) {
      await prefs.setBool(dirtyKey, true);
    } else {
      await prefs.remove(dirtyKey);
    }
  }

  /// 是否有尚未同步的本地改动。
  Future<bool> hasPendingSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(dirtyKey) ?? false;
  }

  /// 当前主数据原文（同步时用来确认上传期间没有新的保存）。
  Future<String?> rawSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  /// 仅当主数据仍等于 [raw] 时清除待同步标记；上传期间有新保存则保留标记。
  Future<bool> markSyncedIfUnchanged(String? raw) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(key) != raw) return false;
    await prefs.remove(dirtyKey);
    return true;
  }

  /// 同步成功后清除待同步标记（由 16.2 调用）。
  Future<void> markSynced() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(dirtyKey);
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    await prefs.remove(backupKey);
    await prefs.remove(dirtyKey);
  }
}
