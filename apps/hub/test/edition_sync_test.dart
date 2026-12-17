import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/edition_nav.dart';
import 'package:lelexue_hub/edition_store.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 测试用假选择（不是课本内容）。
const _c = VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3b');

class _FailingStorage extends InMemoryProgressStorage {
  @override
  Future<void> write(ProgressKey key, String value) async =>
      throw StateError('boom');
  @override
  Future<String?> read(ProgressKey key) async => throw StateError('boom');
}

void main() {
  test('写入同时进入进度存储，另一台设备登录后取回', () async {
    final storage = InMemoryProgressStorage();
    SyncedEditionMemory(InMemoryEditionMemory(), storage)
        .write('u1', 'math', _c);
    await Future<void>.delayed(Duration.zero);

    final other = SyncedEditionMemory(InMemoryEditionMemory(), storage);
    expect(other.read('u1', 'math'), isNull);
    await other.restore('u1', 'math');
    final got = other.read('u1', 'math');
    expect(got?.edition, 'aaa');
    expect(got?.volume, 'g3b');
    await other.restore('u2', 'math');
    expect(other.read('u2', 'math'), isNull, reason: '键含 userId');
  });

  test('本地已有记忆时不被取回覆盖', () async {
    final storage = InMemoryProgressStorage();
    SyncedEditionMemory(InMemoryEditionMemory(), storage)
        .write('u1', 'math', _c);
    await Future<void>.delayed(Duration.zero);
    final local = InMemoryEditionMemory()
      ..write('u1', 'math',
          const VolumeChoice(edition: 'bbb', grade: 4, volume: 'g4a'));
    await SyncedEditionMemory(local, storage).restore('u1', 'math');
    expect(local.read('u1', 'math')?.edition, 'bbb');
  });

  test('存储失败或数据损坏不影响导航', () async {
    final m = SyncedEditionMemory(InMemoryEditionMemory(), _FailingStorage());
    m.write('u1', 'math', _c);
    expect(m.read('u1', 'math')?.volume, 'g3b');
    await m.restore('u9', 'math');
    await Future<void>.delayed(Duration.zero);

    final bad = InMemoryProgressStorage();
    await bad.write(
        ProgressKey(
            subject: SubjectCode.math,
            userId: UserId('u1'),
            scope: 'edition'),
        '不是json');
    final m2 = SyncedEditionMemory(InMemoryEditionMemory(), bad);
    await m2.restore('u1', 'math');
    expect(m2.read('u1', 'math'), isNull);
  });
}
