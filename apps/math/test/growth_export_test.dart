// MA-55：成长一页导出——名称表、已上线总数、待复习数。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/growth_export.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  late MathCatalog cat;
  setUp(() {
    cat = MathCatalog.parse(
      File('assets/pep/g3a/catalog.json').readAsStringSync(),
    );
  });
  tearDown(resetMathReviewDueReader);

  test('名称表来自内容包，键为完整编号，名称非空', () {
    final names = mathKnowledgePointNames(cat);
    expect(names, isNotEmpty);
    final first = cat.lessons.first;
    for (final id in first.kpIds) {
      expect(names[id], first.name);
    }
    expect(names.values.every((n) => n.isNotEmpty), isTrue);
  });

  test('已上线总数等于课表知识点去重数，且与名称表一致', () {
    final total = mathOnlineKnowledgePointCount(cat);
    expect(total, {for (final l in cat.lessons) ...l.kpIds}.length);
    expect(total, mathKnowledgePointNames(cat).length);
  });

  test('课名为空的知识点不导出', () {
    final c = MathCatalog.parse(
      '{"edition":"pep","volume":"g3a","kpPrefix":"math.g3.v1","units":['
      '{"no":1,"title":"u","guideOpening":"g","entryText":"e","unlockLevel":1,'
      '"allowedGames":[],"lessons":[{"no":1,"title":"  ","kps":["k001"]},'
      '{"no":2,"title":"有名","kps":["k002"]}]}]}',
    );
    expect(mathKnowledgePointNames(c).keys, ['math.g3.v1.u01.k002']);
  });

  test('dueCount 无调度记录返回 0；可安装读取器；异常与负数按 0', () async {
    expect(await dueCount('u1'), 0);
    installMathReviewDueReader((id) async => id == 'u1' ? 3 : -1);
    expect(await dueCount('u1'), 3);
    expect(await dueCount('u2'), 0);
    installMathReviewDueReader((_) async => throw StateError('x'));
    expect(await dueCount('u1'), 0);
  });

  test('mathStartedCount：本机已发放的知识点去重计数，空进度为 0', () async {
    final id = cat.lessons.first.kpIds.first;
    final storage = InMemoryProgressStorage();
    expect(await mathStartedCount('u1', catalog: cat, storage: storage), 0);
    await MathProgressRepository(storage, userId: UserId('u1')).save(
      XpLedger.restore(xp: 5, awarded: ['$id|1', '$id|2']),
    );
    expect(await mathStartedCount('u1', catalog: cat, storage: storage), 1);
    expect(await mathStartedCount('u2', catalog: cat, storage: storage), 0);
  });
}
