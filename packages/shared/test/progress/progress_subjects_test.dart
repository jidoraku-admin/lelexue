// S-38-c 共通侧：数学、语文、化学按文档调用学习进度存取的联调测试。
import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:test/test.dart';

void main() {
  const subjects = [SubjectCode.math, SubjectCode.chinese, SubjectCode.chemistry];

  for (final subject in subjects) {
    test('${subject.wireName}: per-user save and reload across sessions', () async {
      final storage = InMemoryProgressStorage();
      ProgressKey key(String u) =>
          ProgressKey(subject: subject, userId: UserId(u), scope: 'unit1.progress');
      await storage.write(key('stu1'), jsonEncode({'level': 3, 'xp': 120}));
      await storage.write(key('stu2'), jsonEncode({'level': 1, 'xp': 10}));
      // 新会话：重建 key 后读到同样内容，用户之间互不可见。
      final a = jsonDecode((await storage.read(key('stu1')))!) as Map<String, dynamic>;
      final b = jsonDecode((await storage.read(key('stu2')))!) as Map<String, dynamic>;
      expect(a['level'], 3);
      expect(b['level'], 1);
      await storage.remove(key('stu1'));
      expect(await storage.read(key('stu1')), isNull);
      expect(await storage.read(key('stu2')), isNotNull);
    });

    test('${subject.wireName}: legacy key migrates once for first login only', () async {
      final storage = InMemoryProgressStorage();
      String? legacy = jsonEncode({'level': 2});
      Future<bool> login(String u) => migrateLegacyProgress(
            storage: storage,
            subject: subject,
            userId: UserId(u),
            scope: 'unit1.progress',
            legacyRead: () async => legacy,
            legacyRemove: () async => legacy = null,
          );
      expect(await login('stu1'), isTrue);
      expect(await login('stu1'), isFalse);
      expect(await login('stu2'), isFalse);
      expect(legacy, isNull);
    });
  }

  test('same user id in different subjects never collides', () async {
    final storage = InMemoryProgressStorage();
    for (final s in subjects) {
      await storage.write(
          ProgressKey(subject: s, userId: UserId('stu1'), scope: 'unit1.progress'), s.wireName);
    }
    for (final s in subjects) {
      expect(
          await storage.read(
              ProgressKey(subject: s, userId: UserId('stu1'), scope: 'unit1.progress')),
          s.wireName);
    }
  });
}
