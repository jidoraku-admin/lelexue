import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:test/test.dart';

class _FailingWrite extends InMemoryProgressStorage {
  @override
  Future<void> write(ProgressKey key, String value) async => throw StateError('disk');
}

void main() {
  ProgressKey k(String u, {SubjectCode s = SubjectCode.math, String scope = 'unit1.progress'}) =>
      ProgressKey(subject: s, userId: UserId(u), scope: scope);

  group('ProgressKey', () {
    test('serializes subject.userId.scope', () {
      expect(k('u1').value, 'math.u1.unit1.progress');
    });
    test('encodes dots and whitespace in userId', () {
      expect(k('a.b c').value, 'math.a%2Eb%20c.unit1.progress');
    });
    test('different subjects give different keys', () {
      expect(k('u1', s: SubjectCode.english) == k('u1'), isFalse);
    });
    test('rejects bad scope', () {
      expect(() => k('u1', scope: ''), throwsArgumentError);
      expect(() => k('u1', scope: 'Bad'), throwsArgumentError);
      expect(() => k('u1', scope: 'a b'), throwsArgumentError);
      expect(() => k('abc', scope: 'x.abc'), throwsArgumentError);
    });
  });

  group('InMemoryProgressStorage', () {
    test('isolates users', () async {
      final s = InMemoryProgressStorage();
      await s.write(k('u1'), 'v1');
      expect(await s.read(k('u2')), isNull);
      expect(await s.read(k('u1')), 'v1');
    });
    test('remove is idempotent', () async {
      final s = InMemoryProgressStorage();
      await s.remove(k('u1'));
      await s.write(k('u1'), 'x');
      await s.remove(k('u1'));
      expect(await s.read(k('u1')), isNull);
    });
  });

  group('migrateLegacyProgress', () {
    test('copies then removes legacy; second user gets nothing', () async {
      final s = InMemoryProgressStorage();
      String? legacy = 'old';
      Future<bool> run(String u) => migrateLegacyProgress(
            storage: s,
            subject: SubjectCode.english,
            userId: UserId(u),
            scope: 'unit1.progress',
            legacyRead: () async => legacy,
            legacyRemove: () async => legacy = null,
          );
      expect(await run('u1'), isTrue);
      expect(legacy, isNull);
      expect(await s.read(k('u1', s: SubjectCode.english)), 'old');
      expect(await run('u2'), isFalse);
      expect(await s.read(k('u2', s: SubjectCode.english)), isNull);
    });
    test('does not overwrite existing new key', () async {
      final s = InMemoryProgressStorage();
      await s.write(k('u1'), 'new');
      var removed = false;
      final ok = await migrateLegacyProgress(
          storage: s,
          subject: SubjectCode.math,
          userId: UserId('u1'),
          scope: 'unit1.progress',
          legacyRead: () async => 'old',
          legacyRemove: () async => removed = true);
      expect(ok, isFalse);
      expect(removed, isFalse);
      expect(await s.read(k('u1')), 'new');
    });
    test('failed copy keeps legacy', () async {
      var removed = false;
      final ok = await migrateLegacyProgress(
          storage: _FailingWrite(),
          subject: SubjectCode.math,
          userId: UserId('u1'),
          scope: 'unit1.progress',
          legacyRead: () async => 'old',
          legacyRemove: () async => removed = true);
      expect(ok, isFalse);
      expect(removed, isFalse);
    });
  });
}
