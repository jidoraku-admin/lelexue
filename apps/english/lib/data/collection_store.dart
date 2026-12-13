import 'package:shared_preferences/shared_preferences.dart';

/// 收集页的本地存储：已开启宝箱的单元与已拥有的宝箱装饰（WBS 14.5）。
/// 读写失败时按空处理，不影响学习流程。
class CollectionStore {
  const CollectionStore();

  static const String openedKey = 'english.collection.chestOpened.v1';
  static const String decorationsKey = 'english.collection.chestDecorations.v1';

  Future<Set<String>> openedUnits() => _read(openedKey);
  Future<Set<String>> chestDecorations() => _read(decorationsKey);

  Future<void> saveChest({
    required String unit,
    required String decorationId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final opened = {...?prefs.getStringList(openedKey), unit};
      final decos = {...?prefs.getStringList(decorationsKey), decorationId};
      await prefs.setStringList(openedKey, opened.toList());
      await prefs.setStringList(decorationsKey, decos.toList());
    } catch (_) {
      // 存储不可用时忽略，不影响学习流程。
    }
  }

  Future<Set<String>> _read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(key) ?? const <String>[]).toSet();
    } catch (_) {
      return <String>{};
    }
  }
}
