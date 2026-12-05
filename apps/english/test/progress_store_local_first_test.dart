import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('保存后可读回，并置待同步标记', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 5));
    expect((await store.load()).xp, 5);
    expect(await store.hasPendingSync(), isTrue);
    await store.markSynced();
    expect(await store.hasPendingSync(), isFalse);
  });

  test('主数据损坏时回退到上一版备份', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 5));
    await store.save(Progress(xp: 9));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(store.key, 'broken');
    expect((await store.load()).xp, 5);
  });

  test('主数据与备份都损坏时返回空进度，不抛错', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(store.key, 'x');
    await prefs.setString(store.backupKey, 'y');
    expect((await store.load()).xp, 0);
  });

  test('损坏的主数据不会覆盖完好的备份', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 5));
    await store.save(Progress(xp: 9));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(store.key, 'broken');
    await store.save(Progress(xp: 12));
    expect((await store.load()).xp, 12);
    expect(prefs.getString(store.backupKey), contains('"xp":5'));
  });

  test('reset 清除全部本地数据', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 5));
    await store.reset();
    expect((await store.load()).xp, 0);
    expect(await store.hasPendingSync(), isFalse);
  });
}
