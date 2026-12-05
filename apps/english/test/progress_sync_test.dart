import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/progress_sync.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('断网失败保留数据与标记，恢复后上传并清标记', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 7));
    var online = false;
    final sent = <String>[];
    final sync = ProgressSync(
      uploader: (c, j) async {
        if (!online) throw Exception('offline');
        sent.add(c);
      },
    );
    expect(await sync.flush([store]), ['Unit 1']);
    expect(await store.hasPendingSync(), isTrue);
    expect((await store.load()).xp, 7);
    expect(sync.nextDelay, const Duration(seconds: 1));
    online = true;
    expect(await sync.flush([store]), isEmpty);
    expect(sent, ['Unit 1']);
    expect(await store.hasPendingSync(), isFalse);
    expect(sync.failures, 0);
  });

  test('无待同步标记的单元不上传', () async {
    final store = ProgressStore(unitCode: 'Unit 2');
    var calls = 0;
    final sync = ProgressSync(uploader: (c, j) async => calls++);
    await sync.flush([store]);
    expect(calls, 0);
  });

  test('上传期间有新保存则保留标记', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 1));
    final sync = ProgressSync(
      uploader: (c, j) async {
        await store.save(Progress(xp: 2));
      },
    );
    expect(await sync.flush([store]), ['Unit 1']);
    expect(await store.hasPendingSync(), isTrue);
  });

  test('退避指数增长并封顶', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(xp: 1));
    final sync = ProgressSync(
      maxBackoff: const Duration(seconds: 4),
      uploader: (c, j) async => throw Exception('x'),
    );
    final ds = <Duration>[];
    for (var i = 0; i < 4; i++) {
      await sync.flush([store]);
      ds.add(sync.nextDelay);
    }
    expect(ds.map((d) => d.inSeconds), [1, 2, 4, 4]);
  });
}
