/// S-38-c 共通侧联调：数学、语文、化学、英语四科共用同一存储时的 UserId 键隔离与迁移。
/// 学科内接入（数学 MA-12-a、语文 CH-16、化学 C1-10-b）由各学科对话在其目录完成。
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:test/test.dart';

void main() {
  const subjects = [
    SubjectCode.math,
    SubjectCode.chinese,
    SubjectCode.chemistry,
    SubjectCode.english,
  ];

  ProgressKey key(SubjectCode s, String u) =>
      ProgressKey(subject: s, userId: UserId(u), scope: 'unit1.progress');

  test('same user, different subjects do not collide', () async {
    final store = InMemoryProgressStorage();
    for (final s in subjects) {
      await store.write(key(s, 'u1'), s.wireName);
    }
    for (final s in subjects) {
      expect(await store.read(key(s, 'u1')), s.wireName);
    }
  });

  test('same subject, different users stay isolated', () async {
    final store = InMemoryProgressStorage();
    for (final s in subjects) {
      await store.write(key(s, 'u1'), 'a');
      await store.write(key(s, 'u2'), 'b');
      await store.remove(key(s, 'u1'));
      expect(await store.read(key(s, 'u1')), isNull);
      expect(await store.read(key(s, 'u2')), 'b');
    }
  });

  test('legacy migration goes to the first logged-in user only, per subject', () async {
    final store = InMemoryProgressStorage();
    for (final s in subjects) {
      String? legacy = 'old-${s.wireName}';
      Future<bool> run(String u) => migrateLegacyProgress(
            storage: store,
            subject: s,
            userId: UserId(u),
            scope: 'unit1.progress',
            legacyRead: () async => legacy,
            legacyRemove: () async => legacy = null,
          );
      expect(await run('u1'), isTrue);
      expect(await run('u2'), isFalse);
      expect(await store.read(key(s, 'u1')), 'old-${s.wireName}');
      expect(await store.read(key(s, 'u2')), isNull);
    }
  });
}
