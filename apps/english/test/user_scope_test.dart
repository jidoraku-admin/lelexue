import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/user_scope.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 英语本地数据按学生隔离：换学生不串、旧版数据只给第一个学生并留备份。
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    resetEnglishUserScopeForTest();
  });

  Future<int> xpOf(String unit) async => (await ProgressStore(unitCode: unit).load()).xp;

  test('旧版无编号数据：第一个登录的学生继承，并留一份旧版备份', () async {
    SharedPreferences.setMockInitialValues({
      'english.unit1.progress': '{"xp":7}',
      'english.dailyplan.v1': 'x',
    });
    await ensureEnglishUser('s1');
    expect(await xpOf('Unit 1'), 7);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('englishLegacy.english.unit1.progress'), '{"xp":7}');
    expect(p.getString(activeKey), 's1');
  });

  test('换学生：互相看不到，换回来各自的还在（含待同步标记和列表型键）', () async {
    await ensureEnglishUser('s1');
    await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('english.feedback.queue', ['a']);

    await ensureEnglishUser('s2');
    expect(await xpOf('Unit 1'), 0);
    expect(await ProgressStore(unitCode: 'Unit 1').hasPendingSync(), isFalse);
    expect(p.getStringList('english.feedback.queue'), isNull);
    await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 9));
    await ProgressStore(unitCode: 'Unit 2').save(Progress(xp: 2));

    await ensureEnglishUser('s1');
    expect(await xpOf('Unit 1'), 5);
    expect(await xpOf('Unit 2'), 0);
    expect(await ProgressStore(unitCode: 'Unit 1').hasPendingSync(), isTrue);
    expect(p.getStringList('english.feedback.queue'), ['a']);

    await ensureEnglishUser('s2');
    expect(await xpOf('Unit 1'), 9);
    expect(await xpOf('Unit 2'), 2);
  });

  test('同时多次调用也只换一次，换到同一学生什么都不做', () async {
    await ensureEnglishUser('s1');
    await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    await Future.wait([ensureEnglishUser('s2'), ensureEnglishUser('s2')]);
    await Future.wait([ensureEnglishUser('s1'), ensureEnglishUser('s1')]);
    expect(await xpOf('Unit 1'), 5);
  });

  test('账号删除：只清这名学生的，别的学生不动', () async {
    SharedPreferences.setMockInitialValues({'english.unit1.progress': '{"xp":7}'});
    await ensureEnglishUser('s1'); // 继承旧版
    await ensureEnglishUser('s2');
    await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 3));
    await wipeEnglishUserData('s1'); // s1 已收起
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys().where((k) => k.startsWith('englishUser.s1.')), isEmpty);
    expect(p.getKeys().where((k) => k.startsWith('englishLegacy.')), isEmpty);
    expect(await xpOf('Unit 1'), 3); // s2 还在
    await wipeEnglishUserData('s2'); // 正在用的
    expect(p.getKeys().where((k) => k.startsWith('english.')), isEmpty);
  });
}
