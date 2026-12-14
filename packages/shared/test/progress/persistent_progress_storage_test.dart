import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final key = ProgressKey(
      subject: SubjectCode.math, userId: UserId('s-1'), scope: 'unit01');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressStorageHolder.resetForTest();
  });

  test('写入后重新打开（模拟重启）仍可读到', () async {
    final a = await PersistentProgressStorage.open();
    await a.write(key, 'v1');
    final b = await PersistentProgressStorage.open();
    expect(await b.read(key), 'v1');
  });

  test('覆盖写与删除；删除不存在的键也成功', () async {
    final s = await PersistentProgressStorage.open();
    await s.write(key, 'a');
    await s.write(key, 'b');
    expect(await s.read(key), 'b');
    await s.remove(key);
    expect(await s.read(key), isNull);
    await s.remove(key);
  });

  test('不同用户互不串键', () async {
    final s = await PersistentProgressStorage.open();
    final other = ProgressKey(
        subject: SubjectCode.math, userId: UserId('s-2'), scope: 'unit01');
    await s.write(key, 'x');
    expect(await s.read(other), isNull);
  });

  test('Holder：未注入回退内存；注入后 current 为持久化实现', () async {
    expect(ProgressStorageHolder.isPersistent, isFalse);
    await installPersistentProgressStorage();
    expect(ProgressStorageHolder.isPersistent, isTrue);
    await ProgressStorageHolder.current.write(key, 'v');
    final reopened = await PersistentProgressStorage.open();
    expect(await reopened.read(key), 'v');
  });
}
