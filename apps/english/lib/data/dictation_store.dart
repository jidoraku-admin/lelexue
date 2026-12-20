import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 听写中途进度：只存队列（词序号）与位置，不含个人信息，不同步（0077）。
class DictationStore {
  const DictationStore({required this.unitCode});
  final String unitCode;

  String get key =>
      'english.${unitCode.replaceAll(' ', '').toLowerCase()}.dictation';

  Future<({List<String> texts, List<int> queue, int position})?> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return (
        texts: (m['texts'] as List).cast<String>(),
        queue: (m['queue'] as List).cast<int>(),
        position: m['position'] as int,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(List<String> texts, List<int> queue, int position) async =>
      (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode({'texts': texts, 'queue': queue, 'position': position}),
      );

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(key);
}
