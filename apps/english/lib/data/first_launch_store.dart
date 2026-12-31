import 'package:shared_preferences/shared_preferences.dart';

/// 「首次体验已完成」标记的本地存储（WBS 4.3）。
///
/// 读取失败按「已完成」处理：宁可少播一次开场，也不能在存储不可用时每次启动都重播。
class FirstLaunchStore {
  const FirstLaunchStore();

  static const String key = 'english.firstExperience.done.v1';

  Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (_) {
      // 存储不可用时忽略，不影响学习流程。
    }
  }

  static const String diagnosticKey = 'english.diagnostic.done.v1';

  /// 入门小测是否已做过或已忽略。读取失败按「已做」处理，不再提示。
  Future<bool> isDiagnosticDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(diagnosticKey) ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> markDiagnosticDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(diagnosticKey, true);
    } catch (_) {}
  }
}
