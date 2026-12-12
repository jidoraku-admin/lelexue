import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/content/content_package.dart';
import 'package:shared/content/content_reader.dart';

const registry = <String, String>{'math.observe_choice': 'choice'};

Map<String, dynamic> item(int n) => {
      'id': 'math.g3.v1.u02.i${n.toString().padLeft(3, '0')}',
      'subject': 'math',
      'stage': 'primary',
      'grade': 3,
      'volume': 1,
      'unit': 'u02',
      'knowledgePoints': ['math.g3.v1.u02.k001'],
      'itemType': 'math.observe_choice',
      'difficulty': 1,
      'stem': {'text': '算一算 $n'},
      'options': [
        {'text': '1'},
        {'text': '2'},
        {'text': '3'}
      ],
      'answer': {'kind': 'choice', 'index': 1},
      'explanation': {'text': '略'},
      'source': {'origin': 'original', 'reference': '概括', 'generator': 'manual'},
      'version': 1,
      'status': 'published',
      'review': {'reviewer': 'human-1', 'result': 'pass', 'reviewedAt': '2026-12-11T00:00:00Z'},
    };

class FakeSubject implements SubjectPublishedReader {
  FakeSubject(this.items);
  final List<Map<String, dynamic>> items;
  @override
  String get subject => 'math';
  @override
  List<Map<String, dynamic>> publishedItems(String unitRef) => items;
  @override
  Map<String, AssetFile> assets(String unitRef) => const {};
}

/// 内存传输：按版本存放包字节，[pointer] 为发布指针。
class FakeTransport implements ContentTransport {
  final Map<int, Manifest> manifests = {};
  final Map<int, Map<String, List<int>>> files = {};
  int pointer = 0;
  bool offline = false;
  final Set<int> corrupt = {};

  void publish(List<Map<String, dynamic>> items, {int? prev}) {
    final m = assembleFromSubject(FakeSubject(items),
        unitRef: 'g3v1-u2',
        stage: 'primary',
        grade: 3,
        volume: 1,
        schemaVersion: 1,
        createdAt: DateTime.utc(2026, 12, 11),
        historicVersions: manifests.keys,
        prev: prev,
        registry: registry);
    manifests[m.version] = m;
    files[m.version] = {
      for (var i = 0; i < items.length; i++)
        m.items[i].path: utf8.encode(canonicalJson(items[i]))
    };
    pointer = m.version;
  }

  @override
  Future<Manifest> getLatest(String packageId) async {
    if (offline) throw StateError('网络不可用');
    return manifests[pointer]!;
  }

  @override
  Future<List<int>> fetchItem(String packageId, int version, String path) async {
    if (offline) throw StateError('网络不可用');
    final b = files[version]![path]!;
    return corrupt.contains(version) ? [...b, 0] : b;
  }

  @override
  Future<List<int>> fetchAsset(String packageId, int version, String path) async =>
      files[version]![path]!;
}

void main() {
  const id = 'math/g3v1-u2';

  Future<(FakeTransport, ContentReader, MemoryContentStore)> setup() async {
    final t = FakeTransport()..publish([item(1)]);
    final store = MemoryContentStore();
    final r = ContentReader(t, store);
    await r.sync(id);
    t.publish([item(1), item(2)], prev: 1);
    await r.sync(id);
    t.publish([item(1), item(2), item(3)], prev: 2);
    await r.sync(id);
    return (t, r, store);
  }

  List<Object?> ids(ContentReader r) => r.readQuestions(id).map((q) => q['id']).toList();

  test('连续升级 v1→v2→v3 后依次回滚 v2→v1，题目内容与对应版本一致', () async {
    final (t, r, store) = await setup();
    expect(store.current(id)!.version, 3);
    expect(ids(r), hasLength(3));
    t.pointer = 2;
    expect((await r.sync(id)).version, 2);
    expect(ids(r), ['math.g3.v1.u02.i001', 'math.g3.v1.u02.i002']);
    t.pointer = 1;
    expect((await r.sync(id)).version, 1);
    expect(ids(r), ['math.g3.v1.u02.i001']);
  });

  test('回滚后再前进到新版：指针回到 v3 同样生效', () async {
    final (t, r, _) = await setup();
    t.pointer = 1;
    await r.sync(id);
    t.pointer = 3;
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.updated);
    expect(res.version, 3);
    expect(ids(r), hasLength(3));
  });

  test('回滚目标包校验失败：保留当前较新版本，不降级到坏包', () async {
    final (t, r, store) = await setup();
    t.pointer = 2;
    t.corrupt.add(2);
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.keptOld);
    expect(res.version, 3);
    expect(store.current(id)!.version, 3);
    expect(ids(r), hasLength(3));
  });

  test('回滚时离线：保留当前版本，恢复网络后完成回滚', () async {
    final (t, r, _) = await setup();
    t.pointer = 1;
    t.offline = true;
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.keptOld);
    expect(res.version, 3);
    t.offline = false;
    expect((await r.sync(id)).version, 1);
    expect(ids(r), hasLength(1));
  });

  test('同一指针重复同步：回滚后再次同步为 upToDate', () async {
    final (t, r, _) = await setup();
    t.pointer = 2;
    await r.sync(id);
    expect((await r.sync(id)).outcome, SyncOutcome.upToDate);
  });

  test('版本切换只影响所属包，另一包版本不变', () async {
    final (t, r, store) = await setup();
    const other = 'math/other';
    expect(store.current(other), isNull);
    t.pointer = 1;
    await r.sync(id);
    expect(store.current(other), isNull);
    expect(store.current(id)!.version, 1);
  });
}
