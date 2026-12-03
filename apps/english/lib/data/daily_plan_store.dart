import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/daily_plan.dart';

/// 每日计划账本的本地存储（Web 使用 localStorage，移动端使用系统存储）。
///
/// 账本是纯数据，只保存每日任务与完成情况；读取失败时返回空账本，不影响学习流程。
class DailyPlanStore {
  const DailyPlanStore();

  static const String key = 'english.dailyplan.v1';

  Future<DailyPlanLedger> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return DailyPlanLedger();
      return DailyPlanLedger.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // 存储不可用或数据损坏时按空账本处理，学习流程照常进行。
      return DailyPlanLedger();
    }
  }

  Future<void> save(DailyPlanLedger ledger) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(ledger.toJson()));
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
