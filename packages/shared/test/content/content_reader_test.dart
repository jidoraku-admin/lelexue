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

  test('首次同步：下载校验后落盘，可按清单顺序读题', () async {
    final t = FakeTransport()..publish([item(2), item(1)]);
    final r = ContentReader(t, MemoryContentStore());
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.updated);
    expect(res.version, 1);
    expect(r.readQuestions(id).map((q) => q['id']).toList(),
        ['math.g3.v1.u02.i002', 'math.g3.v1.u02.i001']);
  });

  test('版本相同不重复下载', () async {
    final t = FakeTransport()..publish([item(1)]);
    final r = ContentReader(t, MemoryContentStore());
    await r.sync(id);
    expect((await r.sync(id)).outcome, SyncOutcome.upToDate);
  });

  test('新版本替换旧版；回滚到更低版本同样替换（以指针为准）', () async {
    final t = FakeTransport()..publish([item(1)]);
    final r = ContentReader(t, MemoryContentStore());
    await r.sync(id);
    t.publish([item(1), item(2)], prev: 1);
    expect((await r.sync(id)).version, 2);
    expect(r.readQuestions(id), hasLength(2));
    t.pointer = 1; // 回滚
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.updated);
    expect(res.version, 1);
    expect(r.readQuestions(id), hasLength(1));
  });

  test('校验失败保留旧版并返回 integrityFailed', () async {
    final t = FakeTransport()..publish([item(1)]);
    final store = MemoryContentStore();
    final r = ContentReader(t, store);
    await r.sync(id);
    t.publish([item(1), item(2)], prev: 1);
    t.corrupt.add(2);
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.keptOld);
    expect(res.version, 1);
    expect(res.error!.code, ContentError.integrityFailed);
    expect(store.current(id)!.version, 1);
    expect(r.readQuestions(id), hasLength(1));
  });

  test('离线失败保留旧版；从未有包时版本为空', () async {
    final t = FakeTransport()..publish([item(1)]);
    final r = ContentReader(t, MemoryContentStore());
    t.offline = true;
    final first = await r.sync(id);
    expect(first.outcome, SyncOutcome.keptOld);
    expect(first.version, isNull);
    expect(r.readQuestions(id), isEmpty);
    t.offline = false;
    await r.sync(id);
    t.offline = true;
    expect((await r.sync(id)).version, 1);
  });

  test('客户端不支持更高题目模型版本：拒绝并保留旧版', () async {
    final t = FakeTransport()..publish([item(1)]);
    final r = ContentReader(t, MemoryContentStore(), supportedSchemaVersion: 0);
    final res = await r.sync(id);
    expect(res.error!.code, ContentError.schemaUnsupported);
    expect(res.version, isNull);
  });

  test('不同包互不影响：同步一个包不改变另一个包的本地版本', () async {
    final t = FakeTransport()..publish([item(1)]);
    final store = MemoryContentStore();
    final r = ContentReader(t, store);
    await r.sync(id);
    expect(store.current('math/other'), isNull);
    expect(r.readQuestions('math/other'), isEmpty);
    expect(r.readQuestions(id), hasLength(1));
  });

  test('从未同步的包读题返回空表', () {
    final r = ContentReader(FakeTransport(), MemoryContentStore());
    expect(r.readQuestions(id), isEmpty);
  });

  test('校验失败且本地从未有包：保留空状态并返回 integrityFailed', () async {
    final t = FakeTransport()..publish([item(1)]);
    t.corrupt.add(1);
    final store = MemoryContentStore();
    final r = ContentReader(t, store);
    final res = await r.sync(id);
    expect(res.outcome, SyncOutcome.keptOld);
    expect(res.version, isNull);
    expect(res.error!.code, ContentError.integrityFailed);
    expect(store.current(id), isNull);
    expect(r.readQuestions(id), isEmpty);
  });

  test('学科适配器含未发布题时组装失败', () {
    final bad = item(1)..['status'] = 'draft';
    expect(
        () => assembleFromSubject(FakeSubject([bad]),
            unitRef: 'g3v1-u2',
            stage: 'primary',
            grade: 3,
            volume: 1,
            schemaVersion: 1,
            createdAt: DateTime.utc(2026, 12, 11),
            registry: registry),
        throwsA(isA<ContentException>()));
  });
}
