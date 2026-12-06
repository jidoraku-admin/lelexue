// S-37-d 验收：提醒与累计（0030 第 7 条：本地累计，只用于提醒，不上报）。
// 验证：源码无网络/上报依赖；提醒级别不含强制锁定；
// 多用户累计互不影响；重启（同一存储新建追踪器）后累计保留。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime.dart';

String _code(String path) =>
    File(path)
        .readAsStringSync()
        .split('\n')
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');

void main() {
  const files = [
    'lib/playtime/playtime.dart',
    'lib/playtime/local_playtime_tracker.dart',
  ];

  test('源码不引用网络、上报或掌握事件通道', () {
    for (final f in files) {
      final c = _code(f);
      for (final w in [
        'dart:io',
        'package:http',
        'dio',
        'HttpClient',
        'MasteryChanged',
        'upload',
      ]) {
        expect(c.contains(w), isFalse, reason: '$f: $w');
      }
    }
  });

  test('提醒级别只有 none/approaching/reached，不含锁定类', () {
    expect(PlaytimeReminder.values.map((e) => e.name).toSet(), {
      'none',
      'approaching',
      'reached',
    });
  });

  test('多用户累计互不影响', () async {
    final tr = LocalPlaytimeTracker(InMemoryPlaytimeStore());
    final a = UserId('a');
    final b = UserId('b');
    final t0 = DateTime(2026, 12, 12, 9);
    await tr.start(a, t0);
    await tr.start(b, t0.add(const Duration(minutes: 3)));
    final now = t0.add(const Duration(minutes: 5));
    expect(await tr.usedSeconds(a, now), 300);
    expect(await tr.usedSeconds(b, now), 120);
  });

  test('重启后（同存储新建追踪器）累计保留并继续计时', () async {
    final store = InMemoryPlaytimeStore();
    final u = UserId('u1');
    final t0 = DateTime(2026, 12, 12, 9);
    await LocalPlaytimeTracker(store).start(u, t0);
    await LocalPlaytimeTracker(store)
        .stop(u, t0.add(const Duration(minutes: 4)));
    final tr2 = LocalPlaytimeTracker(store);
    expect(await tr2.usedSeconds(u, t0.add(const Duration(minutes: 9))), 240);
    await tr2.start(u, t0.add(const Duration(minutes: 10)));
    expect(await tr2.usedSeconds(u, t0.add(const Duration(minutes: 11))), 300);
  });
}
