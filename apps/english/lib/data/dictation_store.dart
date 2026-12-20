import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/dictation.dart';

/// 听写进度的本机存储：只存本组条目与位置，不上传（EN-T-292）。
class DictationStore {
  const DictationStore({required this.unitCode});

  final String unitCode;

  String get key =>
      'english.${unitCode.replaceAll(' ', '').toLowerCase()}.dictation';

  Future<DictationSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return DictationSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(DictationSession s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(s.toJson()));
  }

  /// 一组完成：清掉进度，完成次数加一（只存次数）。
  Future<void> complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    await prefs.setInt('$key.count', (prefs.getInt('$key.count') ?? 0) + 1);
  }

  Future<int> completedCount() async =>
      (await SharedPreferences.getInstance()).getInt('$key.count') ?? 0;
}
