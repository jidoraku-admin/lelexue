import 'package:shared/core/core.dart';
import 'package:shared/gamification/gm.dart';
import 'package:shared/gamification/gm_impl.dart';
import 'package:test/test.dart';

void main() {
  final user = UserId('u1');
  MasteryChanged ev(String id,
          {String kp = 'kp1',
          int level = 1,
          SubjectCode subject = SubjectCode.english,
          UserId? who,
          DateTime? at}) =>
      MasteryChanged(
        eventId: id,
        userId: who ?? user,
        subject: subject,
        knowledgePointId: kp,
        level: level,
        achievedAt: at ?? DateTime.utc(2026, 12, 10, 8),
      );

  InMemoryGM gm({int? cap}) => InMemoryGM(
        pointRules: [
          PointRule(scope: SubjectCode.english, amount: 3, dailyCap: cap),
          PointRule(scope: SubjectCode.chemistry, amount: 2, minLevel: 2),
        ],
        badgeRules: [
          BadgeRule(
            badgeCode: 'cross.first_mastery',
            displayName: 'a',
            description: 'b',
            condition: (_) => true,
          ),
          BadgeRule(
            badgeCode: 'english.level2',
            scope: SubjectCode.english,
            displayName: 'c',
            description: 'd',
            condition: (e) => e.level >= 2,
          ),
        ],
        xpProvider: (e) => 10 * e.level,
      );

  test('duplicate eventId grants nothing twice', () async {
    final g = gm();
    final a = await g.consume(ev('e1'));
    final b = await g.consume(ev('e1'));
    expect(a.pointsGained, 3);
    expect(a.xpGained, 10);
    expect(b.duplicate, isTrue);
    final p = await g.getProgress(user);
    expect(p.points, 3);
    expect(p.xp, 10);
    expect(p.badgeCount, 1);
  });

  test('dedupeKey differs by user, subject, knowledge point and level', () {
    final base = ev('e1').dedupeKey;
    expect(ev('e2').dedupeKey, base);
    expect(ev('e1', who: UserId('u2')).dedupeKey, isNot(base));
    expect(ev('e1', subject: SubjectCode.chemistry).dedupeKey, isNot(base));
    expect(ev('e1', kp: 'kp2').dedupeKey, isNot(base));
    expect(ev('e1', level: 2).dedupeKey, isNot(base));
  });

  test('xp given once per dedupeKey, points still per event', () async {
    final g = gm();
    await g.consume(ev('e1'));
    final r = await g.consume(ev('e2')); // 同知识点同层级
    expect(r.xpGained, 0);
    expect(r.pointsGained, 3);
  });

  test('S-27-b concurrent same eventId grants once', () async {
    final g = gm();
    final rs = await Future.wait([g.consume(ev('e1')), g.consume(ev('e1'))]);
    expect(rs.where((r) => r.duplicate).length, 1);
    final p = await g.getProgress(user);
    expect(p.xp, 10);
    expect(p.points, 3);
  });

  test('S-27-b higher level of same knowledge point grants new xp', () async {
    final g = gm();
    await g.consume(ev('e1'));
    final r = await g.consume(ev('e2', level: 2));
    expect(r.xpGained, 20);
    expect((await g.getProgress(user)).xp, 30);
  });

  test('S-27-b negative xp does not burn the dedupeKey', () async {
    var bad = true;
    final g = InMemoryGM(xpProvider: (e) => bad ? -1 : 5);
    await expectLater(g.consume(ev('e1')), throwsStateError);
    bad = false;
    final r = await g.consume(ev('e2'));
    expect(r.xpGained, 5);
  });

  test('S-27-c replayed batch leaves progress unchanged', () async {
    final g = gm();
    final batch = [ev('e1'), ev('e2', level: 2), ev('e3', kp: 'kp2')];
    for (final e in batch) {
      await g.consume(e);
    }
    final before = await g.getProgress(user);
    for (final e in batch) {
      expect((await g.consume(e)).duplicate, isTrue);
    }
    final after = await g.getProgress(user);
    expect(after.xp, before.xp);
    expect(after.points, before.points);
    expect(after.badgeCount, before.badgeCount);
  });

  test('S-27-c out-of-order levels still grant each level once', () async {
    final g = gm();
    final r2 = await g.consume(ev('e2', level: 2));
    final r1 = await g.consume(ev('e1', level: 1));
    expect(r2.xpGained, 20);
    expect(r1.xpGained, 10);
    expect((await g.consume(ev('e3', level: 2))).xpGained, 0);
    expect((await g.getProgress(user)).xp, 30);
  });

  test('S-27-c same eventId with different payload is still duplicate',
      () async {
    final g = gm();
    await g.consume(ev('e1'));
    final r = await g.consume(ev('e1', kp: 'kp9', level: 3));
    expect(r.duplicate, isTrue);
    expect((await g.getProgress(user)).xp, 10);
  });

  test('S-27-c same knowledge point for two users grants xp to each',
      () async {
    final g = gm();
    await g.consume(ev('e1'));
    final r = await g.consume(ev('e2', who: UserId('u2')));
    expect(r.xpGained, 10);
  });

  test('badge granted once per (user, badgeCode)', () async {
    final g = gm();
    final r1 = await g.consume(ev('e1', kp: 'a', level: 2));
    final r2 = await g.consume(ev('e2', kp: 'b', level: 2));
    expect(r1.newBadges.map((b) => b.badgeCode),
        ['cross.first_mastery', 'english.level2']);
    expect(r2.newBadges, isEmpty);
    expect((await g.listBadges(user)).length, 2);
    // 其他用户独立
    final other = await g.consume(ev('e3', who: UserId('u2')));
    expect(other.newBadges.length, 1);
  });

  test('point rule filters by subject and minLevel', () async {
    final g = gm();
    final low = await g.consume(ev('e1', subject: SubjectCode.chemistry));
    final high =
        await g.consume(ev('e2', subject: SubjectCode.chemistry, level: 2));
    final none = await g.consume(ev('e3', subject: SubjectCode.math));
    expect(low.pointsGained, 0);
    expect(high.pointsGained, 2);
    expect(none.pointsGained, 0);
  });

  test('daily cap limits points per UTC day and resets next day', () async {
    final g = gm(cap: 5);
    expect((await g.consume(ev('e1'))).pointsGained, 3);
    expect((await g.consume(ev('e2'))).pointsGained, 2);
    expect((await g.consume(ev('e3'))).pointsGained, 0);
    final next = await g.consume(ev('e4', at: DateTime.utc(2026, 12, 11, 1)));
    expect(next.pointsGained, 3);
  });

  test('getProgress by subject scope', () async {
    final g = gm();
    await g.consume(ev('e1'));
    await g.consume(ev('e2', subject: SubjectCode.chemistry, level: 2, kp: 'c'));
    final eng = await g.getProgress(user,
        scope: const ProgressScope.subject(SubjectCode.english));
    final all = await g.getProgress(user);
    expect(eng.points, 3);
    expect(eng.xp, 10);
    expect(all.points, 5);
    expect(all.xp, 30);
  });

  test('invalid rules rejected', () {
    expect(() => PointRule(scope: SubjectCode.math, amount: -1),
        throwsArgumentError);
    expect(
        () => BadgeRule(
            badgeCode: 'math.x',
            scope: SubjectCode.english,
            displayName: 'a',
            description: 'b',
            condition: (_) => true),
        throwsArgumentError);
    expect(
        () => BadgeRule(
            badgeCode: 'Cross.X',
            displayName: 'a',
            description: 'b',
            condition: (_) => true),
        throwsArgumentError);
    BadgeRule r() => BadgeRule(
        badgeCode: 'cross.x',
        displayName: 'a',
        description: 'b',
        condition: (_) => true);
    expect(() => InMemoryGM(badgeRules: [r(), r()]), throwsArgumentError);
  });

  test('unknown user has empty progress', () async {
    final p = await gm().getProgress(UserId('nobody'));
    expect((p.xp, p.points, p.badgeCount), (0, 0, 0));
    expect(await gm().listBadges(UserId('nobody')), isEmpty);
  });
}
