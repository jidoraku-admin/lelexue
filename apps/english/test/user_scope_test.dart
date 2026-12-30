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

  group('换到一半被关掉，下次打开接着做完，两个学生的数据都不丢不混', () {
    // 学生 1 在用（Unit 1 xp5），学生 2 之前收起过（Unit 2 xp9）。每个阶段做一半后「重新打开」。
    Map<String, Object> base() => {
      'englishActiveUser': 's1',
      'english.unit1.progress': '{"xp":5}',
      'englishUser.s2.english.unit2.progress': '{"xp":9}',
    };

    Future<void> expectBoth() async {
      // 恢复完成后：当前是 s2（换到一半的目标），再换回 s1 也都在。
      expect(await xpOf('Unit 2'), 9);
      expect(await xpOf('Unit 1'), 0);
      await ensureEnglishUser('s1');
      expect(await xpOf('Unit 1'), 5);
      expect(await xpOf('Unit 2'), 0);
      await ensureEnglishUser('s2');
      expect(await xpOf('Unit 2'), 9);
    }

    test('阶段 1 做了一半（只复制了部分到收纳）', () async {
      SharedPreferences.setMockInitialValues({
        ...base(),
        'englishSwap': 's1|s2|1',
        'englishUser.s1.english.unit1.progress': '{"xp":5}',
      });
      resetEnglishUserScopeForTest();
      await ensureEnglishUser('s1'); // 重新打开的是 s1：先把上次的换完，再换回 s1
      expect(await xpOf('Unit 1'), 5);
      await ensureEnglishUser('s2');
      expect(await xpOf('Unit 2'), 9);
      await ensureEnglishUser('s1');
      expect(await xpOf('Unit 1'), 5);
    });

    test('阶段 2 做了一半（现有的删了一部分）', () async {
      SharedPreferences.setMockInitialValues({
        'englishActiveUser': 's1',
        'englishSwap': 's1|s2|2',
        'englishUser.s1.english.unit1.progress': '{"xp":5}',
        'englishUser.s1.english.unit3.progress': '{"xp":3}',
        'english.unit3.progress': '{"xp":3}', // unit1 已删，unit3 还没删
        'englishUser.s2.english.unit2.progress': '{"xp":9}',
      });
      resetEnglishUserScopeForTest();
      await ensureEnglishUser('s2');
      expect(await xpOf('Unit 2'), 9);
      expect(await xpOf('Unit 1'), 0);
      expect(await xpOf('Unit 3'), 0);
      await ensureEnglishUser('s1');
      expect(await xpOf('Unit 1'), 5);
      expect(await xpOf('Unit 3'), 3);
      expect(await xpOf('Unit 2'), 0);
    });

    test('阶段 3 做了一半（新学生的换回了一部分）', () async {
      SharedPreferences.setMockInitialValues({
        'englishActiveUser': 's1',
        'englishSwap': 's1|s2|3',
        'englishUser.s1.english.unit1.progress': '{"xp":5}',
        'english.unit2.progress': '{"xp":9}', // 已换回
        'englishUser.s2.english.unit4.progress': '{"xp":4}', // 还没换回
      });
      resetEnglishUserScopeForTest();
      await ensureEnglishUser('s1');
      // 先完成换到 s2，再换回 s1：s2 的两个单元都在收纳里，s1 的在现有里
      expect(await xpOf('Unit 1'), 5);
      expect(await xpOf('Unit 2'), 0);
      await ensureEnglishUser('s2');
      expect(await xpOf('Unit 2'), 9);
      expect(await xpOf('Unit 4'), 4);
    });

    test('换完之后记号清掉', () async {
      SharedPreferences.setMockInitialValues(base());
      resetEnglishUserScopeForTest();
      await ensureEnglishUser('s2');
      await expectBoth();
      final p = await SharedPreferences.getInstance();
      expect(p.containsKey('englishSwap'), isFalse);
    });
  });

  test('换学生前先等上一个学生还在路上的保存写完，不会落进新学生名下', () async {
    await ensureEnglishUser('s1');
    final store = ProgressStore(unitCode: 'Unit 1');
    final saving = store.save(Progress(xp: 5)); // 不等它
    await ensureEnglishUser('s2'); // 换之前会等 saving 写完
    await saving;
    expect(await xpOf('Unit 1'), 0); // s2 看不到
    await ensureEnglishUser('s1');
    expect(await xpOf('Unit 1'), 5);
  });

  test('另一个标签页换了学生：这边发现后停止保存', () async {
    await ensureEnglishUser('s1');
    expect(await englishUserStillActive('s1'), isTrue);
    final p = await SharedPreferences.getInstance();
    await p.setString(activeKey, 's2'); // 模拟别的标签页换了人
    expect(await englishUserStillActive('s1'), isFalse);
    englishWritesBlocked = true;
    await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 99));
    expect(p.getString('english.unit1.progress'), isNull); // 没写进去
    englishWritesBlocked = false;
  });
}
