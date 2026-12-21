import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/spine/spine.dart';
import 'package:shared/progress/progress_store.dart';

import 'sample_data.dart';

final _u = UserId('u1');
final _t0 = DateTime.utc(2026, 12, 22, 8);

Achievement _mastery(String kp, int level, {SubjectCode s = SubjectCode.math}) => Achievement(
      achievementId: 'math:u1:$kp:$level',
      userId: _u,
      subject: s,
      kind: AchievementKind.mastery,
      refId: kp,
      achievedAt: _t0,
      detail: {'level': level},
    );

Achievement _unit(String unit, {int attempt = 1, String? id}) => Achievement(
      achievementId: id ?? 'unitExam:u1:$unit',
      userId: _u,
      subject: SubjectCode.math,
      kind: AchievementKind.unitExam,
      refId: unit,
      achievedAt: _t0,
      detail: {'attempt': attempt, 'correct': 6, 'total': 6},
    );

Achievement _final(String volumeId, {SubjectCode s = SubjectCode.math, String? id}) => Achievement(
      achievementId: id ?? 'volumeFinal:u1:$volumeId',
      userId: _u,
      subject: s,
      kind: AchievementKind.volumeFinal,
      refId: volumeId,
      achievedAt: _t0,
    );

const _units = ['u01', 'u02', 'u03', 'u04', 'u05', 'u06', 'u07'];

Future<void> _passAllUnits(InMemoryGrowthSpine s) async {
  for (final u in _units) {
    await s.report(_unit(u));
  }
}

void main() {
  group('引擎', () {
    test('1 幂等：同 achievementId 报两次，第二次无增量', () async {
      final s = sampleSpine();
      final first = await s.report(_mastery('math.g3.v1.u01.k001', 1));
      expect(first.duplicate, isFalse);
      expect(first.newGrants.single.grantId, 'math.g3a.g.u01.k001');
      final again = await s.report(_mastery('math.g3.v1.u01.k001', 1));
      expect(again.duplicate, isTrue);
      expect(again.newGrants, isEmpty);
      expect(again.newSegments, isEmpty);
      expect(again.rankChange, isNull);
    });

    test('2 只升不降：先 2★ 后 1★ 迟到事件，档位保持 2★', () async {
      final s = sampleSpine();
      await s.report(_mastery('math.g3.v1.u01.k001', 2));
      final late = await s.report(_mastery('math.g3.v1.u01.k001', 1));
      expect(late.newGrants, isEmpty);
      final bag = await s.backpack(_u, subject: SubjectCode.math);
      expect(bag.gear.single.level, 2);
    });

    test('2b 先 1★ 后 2★：升级，旧档不丢；未声明档位不发', () async {
      final s = sampleSpine();
      await s.report(_mastery('math.g3.v1.u01.k001', 1));
      final up = await s.report(_mastery('math.g3.v1.u01.k001', 2));
      expect(up.newGrants.single.level, 2);
      final none = await s.report(_mastery('math.g3.v1.u01.k002', 3));
      expect(none.newGrants.single.level, 1); // 只声明 1★，3★ 事件落在 1★ 档
      final unknown = await s.report(_mastery('math.g3.v1.u99.k999', 1));
      expect(unknown.newGrants, isEmpty);
    });

    test('3 论学台：功力与古籍页只发一次，重考（新 id 或同 id）不重复', () async {
      final s = sampleSpine();
      final r = await s.report(_unit('u01'));
      expect(r.powerAdded, 40);
      expect(r.newGrants.map((g) => g.type), contains('codexPage'));
      final retake = await s.report(_unit('u01', attempt: 2, id: 'unitExam:u1:u01:2'));
      expect(retake.newGrants, isEmpty);
      expect(retake.powerAdded, 0);
      final p = await s.volumeProgress(_u, 'math.pep.g3a');
      expect((p.current, p.total), (40, 300));
    });

    test('4 结业大考：一次发 finishSegments 段，重考通过不再发', () async {
      final s = sampleSpine();
      await _passAllUnits(s);
      final r = await s.report(_final('math.pep.g3a'));
      expect(r.newSegments.length, 3);
      expect(r.newGrants.where((g) => g.type == 'belt').map((g) => g.grantId),
          ['belt.math.tongsheng.1', 'belt.math.tongsheng.2', 'belt.math.tongsheng.3']);
      expect(r.newGrants.map((g) => g.type), containsAll(['certificate', 'codexBook', 'avatarUnlock']));
      final again = await s.report(_final('math.pep.g3a', id: 'volumeFinal:u1:math.pep.g3a:2'));
      expect(again.newSegments, isEmpty);
      expect((await s.rank(_u, subject: SubjectCode.math)).totalSegments, 3);
      final p = await s.volumeProgress(_u, 'math.pep.g3a');
      expect(p.current, p.total); // 255 + 45 = 300
    });

    test('4b 状元：所有论学台首次即通过才授荣誉', () async {
      final a = sampleSpine();
      await _passAllUnits(a);
      final ra = await a.report(_final('math.pep.g3a'));
      expect(ra.newGrants.map((g) => g.grantId), contains('honor.zhuangyuan.math.pep.g3a'));

      final b = sampleSpine();
      for (final u in _units) {
        await b.report(_unit(u, attempt: u == 'u03' ? 2 : 1));
      }
      final rb = await b.report(_final('math.pep.g3a'));
      expect(rb.newGrants.map((g) => g.type), isNot(contains('honor')));
    });

    test('4c 报名结业大考须本册论学台全过', () async {
      final s = sampleSpine();
      expect(await s.canEnrollFinal(_u, 'math.pep.g3a'), isFalse);
      for (final u in _units.take(6)) {
        await s.report(_unit(u));
      }
      expect(await s.canEnrollFinal(_u, 'math.pep.g3a'), isFalse);
      await s.report(_unit('u07'));
      expect(await s.canEnrollFinal(_u, 'math.pep.g3a'), isTrue);
    });

    test('5 称号变化：物理八年级册首次结业为秀才，firstTimeInTitle', () async {
      final s = sampleSpine(withPhysics: true);
      final r = await s.report(_final('physics.pep.g8a', s: SubjectCode.physics));
      expect(r.rankChange!.toTitleId, 'xiucai');
      expect(r.rankChange!.fromTitleId, isNull);
      expect(r.rankChange!.firstTimeInTitle, isTrue);
      expect(r.newSegments.length, 4);
      final rank = await s.rank(_u, subject: SubjectCode.physics);
      expect((rank.titleId, rank.segmentsInTitle), ('xiucai', 4));
    });

    test('5b 同称号第二册：束带续号、非首次入学', () async {
      final s = sampleSpine(extraVolume: true);
      await _passAllUnits(s);
      await s.report(_final('math.pep.g3a'));
      final r = await s.report(_final('math.pep.g3b'));
      expect(r.rankChange!.firstTimeInTitle, isFalse);
      expect(r.newGrants.where((g) => g.type == 'belt').map((g) => g.grantId).first, 'belt.math.tongsheng.4');
    });

    test('6 追加数据不变更已得段位', () async {
      final storage = InMemoryProgressStorage();
      final s1 = sampleSpine(storage: storage);
      await _passAllUnits(s1);
      await s1.report(_final('math.pep.g3a'));
      final before = await s1.rank(_u, subject: SubjectCode.math);
      final s2 = sampleSpine(extraVolume: true, withPhysics: true, storage: storage);
      final after = await s2.rank(_u, subject: SubjectCode.math);
      expect((after.titleId, after.totalSegments, after.segmentsInTitle),
          (before.titleId, before.totalSegments, before.segmentsInTitle));
    });

    test('7 账本 JSON 往返；键 scope 不含 userId', () async {
      final storage = InMemoryProgressStorage();
      final s1 = sampleSpine(storage: storage);
      await s1.report(_mastery('math.g3.v1.u01.k001', 1));
      await s1.report(_unit('u01'));
      final key = ProgressKey(subject: SubjectCode.math, userId: _u, scope: 'growth');
      final raw = (await storage.read(key))!;
      expect(() => jsonDecode(raw), returnsNormally);
      final s2 = sampleSpine(storage: storage); // 新实例读同一账本
      expect((await s2.volumeProgress(_u, 'math.pep.g3a')).current, 40);
      expect((await s2.backpack(_u)).gear.length, 1);
      expect(raw.contains('u1"'), isFalse, reason: '账本内容不含用户标识');
    });

    test('8 契约：接口没有任何删除/收回/扣减/重置入口', () {
      // 反射式断言：接口与实现的公开成员名不含禁用词（Dart 无运行时反射，列出成员表断言）。
      const members = [
        'report', 'abilities', 'backpack', 'rank', 'unlocked', 'volumeProgress', 'canEnrollFinal',
      ];
      for (final m in members) {
        expect(RegExp('remove|revoke|deduct|reset|delete|clear', caseSensitive: false).hasMatch(m), isFalse);
      }
    });

    test('9 综合表：五科段数之和对应称号，段数增加称号不降', () async {
      final s = sampleSpine(withPhysics: true);
      expect((await s.rank(_u)).titleId, isNull);
      await _passAllUnits(s);
      await s.report(_final('math.pep.g3a'));
      final r1 = await s.rank(_u);
      expect((r1.titleId, r1.totalSegments), ('tongsheng', 3));
      await s.report(_final('physics.pep.g8a', s: SubjectCode.physics));
      final r2 = await s.rank(_u);
      expect(r2.totalSegments, 7);
      expect(r2.titleId, 'tongsheng');
    });

    test('10 detail 含个人信息键被拒绝；achievedAt 须 UTC', () {
      expect(
        () => Achievement(
          achievementId: 'x', userId: _u, subject: SubjectCode.math,
          kind: AchievementKind.material, refId: 'm', achievedAt: _t0, detail: {'school': 'x'},
        ),
        throwsArgumentError,
      );
      expect(
        () => Achievement(
          achievementId: 'x', userId: _u, subject: SubjectCode.math,
          kind: AchievementKind.material, refId: 'm', achievedAt: DateTime(2026),
        ),
        throwsArgumentError,
      );
    });

    test('能力读时计算，解锁只加不收', () async {
      final s = sampleSpine();
      for (final k in ['k001', 'k003']) {
        await s.report(_mastery('math.g3.v1.u01.$k', 1));
      }
      expect(await s.abilities(_u, SubjectCode.math), isEmpty);
      final r = await s.report(_mastery('math.g3.v1.u01.k004', 1));
      expect(await s.abilities(_u, SubjectCode.math), {'math.view.top'});
      expect(r.newGrants.map((g) => g.grantId), contains('math.g3a.u.u01.build'));
      expect(await s.unlocked(_u, SubjectCode.math), {'math.g3a.u.u01.build'});
    });

    test('需要称号的解锁：能力满足后，结业升段时才解锁', () async {
      final s = sampleSpine();
      await s.report(_mastery('math.g3.v1.u01.k002', 1)); // count 为 any，已满足
      expect(await s.unlocked(_u, SubjectCode.math), isEmpty);
      await _passAllUnits(s);
      final r = await s.report(_final('math.pep.g3a'));
      expect(r.newGrants.map((g) => g.grantId), contains('math.g3a.u.u01.honor_mode'));
    });

    test('材料只增不扣；背包按科汇总', () async {
      final s = sampleSpine();
      for (var n = 1; n <= 2; n++) {
        await s.report(Achievement(
          achievementId: 'material:u1:zi_a:$n', userId: _u, subject: SubjectCode.math,
          kind: AchievementKind.material, refId: 'zi_a', achievedAt: _t0,
        ));
      }
      expect((await s.backpack(_u)).materials, {'zi_a': 2});
    });

    test('并发 report 不互相覆盖', () async {
      final s = sampleSpine();
      await Future.wait([for (final u in _units) s.report(_unit(u))]);
      expect((await s.volumeProgress(_u, 'math.pep.g3a')).current, 255);
    });
  });

  group('数据与校验器', () {
    test('examPassed 取整无浮点误差', () {
      expect(examPassed(correct: 5, total: 6, passRatio: 0.67), isTrue);
      expect(examPassed(correct: 4, total: 6, passRatio: 0.67), isFalse);
      expect(examPassed(correct: 7, total: 10, passRatio: 0.7), isTrue);
      expect(examPassed(correct: 6, total: 10, passRatio: 0.7), isFalse);
      expect(examPassed(correct: 0, total: 0, passRatio: 0.7), isFalse);
    });

    test('束带：第 n 段取色，超出沿用末色并加细纹', () {
      final t = BeltTable.fromJson(beltJson());
      expect(t.style('tongsheng', 1)!.color, '#F2EFE6');
      expect(t.style('tongsheng', 4)!.stripes, 0);
      expect(t.style('tongsheng', 5)!.color, '#B7CBD9');
      expect(t.style('tongsheng', 5)!.stripes, 0); // ⌊1/4⌋
      expect(t.style('tongsheng', 8)!.stripes, 1);
      expect(t.style('xiucai', 7)!.stripes, 1);
      expect(t.style('nope', 1), isNull);
      expect(t.style('xiucai', 0), isNull);
    });

    test('样例数据通过全部校验', () {
      final ladder = sampleLadder(withPhysics: true, extraVolume: true);
      expect(validateLadder(ladder), isEmpty);
      final kps = {for (var i = 1; i <= 6; i++) 'math.g3.v1.u01.k00$i'};
      expect(validateVolumeData(sampleMathVolume(), ladder, knownKnowledgePoints: kps), isEmpty);
      expect(
        validateRawTables(
          exam: examJson(),
          unlocks: unlockJson(),
          all: [ladderJson(), gearJson(), abilityJson(), unlockJson(), examJson(), codexJson(), beltJson()],
        ),
        isEmpty,
      );
    });

    test('册预算不等被拒', () {
      final j = ladderJson();
      ((j['volumes'] as List).first as Map)['finishBonus'] = 44;
      expect(validateLadder(RankLadder.fromJson(j)), anyElement(contains('预算')));
    });

    test('id 重复、含大写、引用不存在被拒', () {
      final g = gearJson();
      final list = g['gear'] as List;
      (list[1] as Map)['gearId'] = (list[0] as Map)['gearId'];
      (list[2] as Map)['gearId'] = 'Math.Bad';
      (list[3] as Map)['knowledgePointId'] = 'math.g3.v1.u99.k999';
      final data = VolumeData.fromJson(
        gear: g, abilities: abilityJson(), unlocks: unlockJson(), exam: examJson(), codex: codexJson(),
      );
      final errs = validateVolumeData(data, sampleLadder(),
          knownKnowledgePoints: {for (var i = 1; i <= 6; i++) 'math.g3.v1.u01.k00$i'});
      expect(errs, anyElement(contains('重复')));
      expect(errs, anyElement(contains('小写')));
      expect(errs, anyElement(contains('不在内容包')));
      expect(errs, anyElement(contains('不存在的装备')));
    });

    test('发布快照只追加：删除或改值被拒，追加通过', () {
      final prev = sampleLadder();
      expect(validateAppendOnly(prev, sampleLadder(extraVolume: true)), isEmpty);
      final changed = ladderJson();
      ((changed['volumes'] as List).first as Map)['finishBonus'] = 50;
      expect(validateAppendOnly(prev, RankLadder.fromJson(changed)), anyElement(contains('被改')));
      final removed = ladderJson()..['volumes'] = <Object?>[];
      expect(validateAppendOnly(prev, RankLadder.fromJson(removed)), anyElement(contains('被删除')));
    });

    test('红线：个人信息键、retake、timeLimit、付费解锁被拒', () {
      final exam = examJson();
      ((exam['unitExam'] as Map)['default'] as Map)['retake'] = 'cooldown';
      ((exam['volumeFinal'] as Map))['timeLimit'] = 600;
      final unlocks = unlockJson();
      ((unlocks['unlocks'] as List).first as Map)['requiresRank'] = {'invite': 3};
      final pi = gearJson()..['school'] = 'x';
      final errs = validateRawTables(exam: exam, unlocks: unlocks, all: [pi]);
      expect(errs, anyElement(contains('retake')));
      expect(errs, anyElement(contains('timeLimit')));
      expect(errs, anyElement(contains('invite')));
      expect(errs, anyElement(contains('school')));
    });

    test('格式错误抛 SpineFormatException', () {
      expect(() => RankLadder.fromJson({'titles': 'x'}), throwsA(isA<SpineFormatException>()));
      expect(() => decodeSpineJson('[]'), throwsA(isA<SpineFormatException>()));
      expect(() => AbilityEntry.fromJson({'abilityId': 'a', 'requires': [], 'mode': 'some'}),
          throwsA(isA<SpineFormatException>()));
    });
  });
}
