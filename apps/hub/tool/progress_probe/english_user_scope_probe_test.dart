// 英语本地键按学生换入换出（PR #8877）的旧进度验证探针（只读逻辑，不属于常规测试）。
// 载入旧版跑出的进度快照（PROBE_FIXTURE），按三步核对：
//  1 旧数据归第一个登录的学生：english.* 与旧版逐键逐值相同，并有 englishLegacy.* 备份；
//  2 第二个学生登录读到的是空白，不看见第一个学生的数据；第一个学生的整体收进 englishUser.<编号>.*；
//  3 换回第一个学生：english.* 恢复为原样（加上他自己新写的），第二个学生写的不串过来；
//  同时其它四科与 hub 的 lelexue.progress.* 键全程不变。只用自造数据。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/user_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> _live(SharedPreferences p) => {
      for (final k in p.getKeys().where((k) => k.startsWith('english.')))
        k: p.get(k)!,
    };

Map<String, Object> _others(SharedPreferences p) => {
      for (final k in p.getKeys().where((k) =>
          !k.startsWith('english')))
        k: p.get(k)!,
    };

void main() {
  final fixture = Platform.environment['PROBE_FIXTURE'];
  final out = Platform.environment['PROBE_OUT'];

  test('英语换学生：迁移一条不少、两个学生不串', () async {
    expect(fixture, isNotNull);
    final snap = jsonDecode(File(fixture!).readAsStringSync()) as Map<String, dynamic>;
    final prefsInit = <String, Object>{
      for (final e in (snap['prefs'] as Map<String, dynamic>).entries) e.key: e.value as Object,
      // 其它四科与 hub 的进度键（旧版就是带用户编号的）一起放进来，核对全程不变
      for (final e in (snap['progress'] as Map<String, dynamic>).entries)
        'lelexue.progress.${e.key}': e.value as String,
    };
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(prefsInit);
    resetEnglishUserScopeForTest();
    final p = await SharedPreferences.getInstance();
    final e0 = _live(p);
    final o0 = _others(p);
    final report = <String, Object>{'englishKeysBefore': e0.length, 'otherKeys': o0.length};
    expect(e0, isNotEmpty, reason: '快照里必须有英语旧键');

    // 1 第一个学生登录
    await ensureEnglishUser('s-a');
    await p.reload();
    final e1 = _live(p);
    expect(e1, e0, reason: '旧数据迁给第一个登录学生后，english.* 与旧版逐键逐值相同');
    for (final k in e0.keys) {
      expect(p.get('englishLegacy.$k'), e0[k], reason: '备份缺 $k');
    }
    expect(p.getString('englishActiveUser'), 's-a');
    expect(_others(p), o0);

    // 学生 A 新写一条
    await p.setString('english.unit9.progress', 'A-new');

    // 2 第二个学生登录
    await ensureEnglishUser('s-b');
    await p.reload();
    expect(_live(p), isEmpty, reason: '学生 B 不应看见 A 的任何英语数据');
    for (final k in e0.keys) {
      expect(p.get('englishUser.s-a.$k'), e0[k], reason: 'A 的 $k 没收好');
    }
    expect(p.getString('englishUser.s-a.english.unit9.progress'), 'A-new');
    expect(p.getString('englishActiveUser'), 's-b');
    expect(_others(p), o0, reason: '换学生不得动其它科');
    await p.setString('english.unit1.progress', 'B-only');

    // 3 换回学生 A
    await ensureEnglishUser('s-a');
    await p.reload();
    final e3 = _live(p);
    expect(e3['english.unit9.progress'], 'A-new');
    expect(e3['english.unit1.progress'], e0['english.unit1.progress'], reason: 'A 的 unit1 不能被 B 覆盖');
    final expected = {...e0, 'english.unit9.progress': 'A-new'};
    expect(e3, expected, reason: '换回 A：恢复为原样加他自己新写的，B 的不串过来');
    expect(p.getString('englishUser.s-b.english.unit1.progress'), 'B-only');
    // 备份始终不动（回滚到旧版仍有原进度）
    for (final k in e0.keys) {
      expect(p.get('englishLegacy.$k'), e0[k]);
    }
    // 再换到 B：B 的写入回来
    await ensureEnglishUser('s-b');
    await p.reload();
    expect(_live(p), {'english.unit1.progress': 'B-only'});
    expect(_others(p), o0);
    report.addAll({'result': 'pass', 'englishKeysCompared': e0.length});
    if (out != null) File(out).writeAsStringSync(jsonEncode(report));
  });
}
