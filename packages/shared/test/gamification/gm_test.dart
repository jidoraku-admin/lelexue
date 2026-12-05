import 'package:shared/core/core.dart';
import 'package:shared/gamification/gm.dart';
import 'package:test/test.dart';

class _FakeGM implements GM {
  final _seen = <String>{};
  int xp = 0;

  @override
  Future<GameResult> consume(MasteryChanged event) async {
    if (!_seen.add(event.eventId)) {
      return GameResult(eventId: event.eventId, duplicate: true);
    }
    xp += 10;
    return GameResult(eventId: event.eventId, duplicate: false, xpGained: 10);
  }

  @override
  Future<Progress> getProgress(UserId userId, {ProgressScope? scope}) async =>
      Progress(
        userId: userId,
        scope: scope ?? const ProgressScope.global(),
        xp: xp,
        points: 0,
        badgeCount: 0,
      );

  @override
  Future<List<Badge>> listBadges(UserId userId) async => [];
}

void main() {
  final user = UserId('u1');
  MasteryChanged event(String id) => MasteryChanged(
        eventId: id,
        userId: user,
        subject: SubjectCode.english,
        knowledgePointId: 'kp1',
        level: 2,
        achievedAt: DateTime.utc(2026, 12, 4),
      );

  test('consume is idempotent by eventId', () async {
    final gm = _FakeGM();
    final first = await gm.consume(event('e1'));
    final second = await gm.consume(event('e1'));
    expect(first.duplicate, isFalse);
    expect(first.xpGained, 10);
    expect(second.duplicate, isTrue);
    expect(second.xpGained, 0);
    expect((await gm.getProgress(user)).xp, 10);
  });

  test('getProgress defaults to global scope', () async {
    final p = await _FakeGM().getProgress(user);
    expect(p.scope.isGlobal, isTrue);
    final s = await _FakeGM()
        .getProgress(user, scope: const ProgressScope.subject(SubjectCode.math));
    expect(s.scope, const ProgressScope.subject(SubjectCode.math));
    expect(s.scope.isGlobal, isFalse);
  });

  test('duplicate GameResult must carry no gains', () {
    expect(
      () => GameResult(eventId: 'e', duplicate: true, xpGained: 1),
      throwsArgumentError,
    );
  });

  test('Badge validates code and UTC time', () {
    expect(
      () => Badge(
          badgeCode: ' ',
          displayName: 'a',
          description: 'b',
          grantedAt: DateTime.utc(2026)),
      throwsArgumentError,
    );
    expect(
      () => Badge(
          badgeCode: 'english.x',
          displayName: 'a',
          description: 'b',
          grantedAt: DateTime(2026)),
      throwsArgumentError,
    );
  });

  test('Progress rejects negatives', () {
    expect(
      () => Progress(
          userId: user,
          scope: const ProgressScope.global(),
          xp: -1,
          points: 0,
          badgeCount: 0),
      throwsArgumentError,
    );
  });
}
