import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/content/content_package.dart';

const registry = <String, String>{'math.observe_choice': 'choice'};

Map<String, dynamic> item(int n, {String status = 'published', String? image}) => {
      'id': 'math.g3.v1.u02.i${n.toString().padLeft(3, '0')}',
      'subject': 'math',
      'stage': 'primary',
      'grade': 3,
      'volume': 1,
      'unit': 'u02',
      'knowledgePoints': ['math.g3.v1.u02.k001'],
      'itemType': 'math.observe_choice',
      'difficulty': 1,
      'stem': {'text': '算一算 $n', if (image != null) 'image': image},
      'options': [
        {'text': '1'},
        {'text': '2'},
        {'text': '3'}
      ],
      'answer': {'kind': 'choice', 'index': 1},
      'explanation': {'text': '略'},
      'source': {'origin': 'original', 'reference': '概括', 'generator': 'manual'},
      'version': 1,
      'status': status,
      if (status == 'published')
        'review': {'reviewer': 'human-1', 'result': 'pass', 'reviewedAt': '2026-12-11T00:00:00Z'},
    };

Manifest build(List<Map<String, dynamic>> items,
        {Map<String, AssetFile> assets = const {},
        Iterable<int> history = const [],
        int? prev}) =>
    assemble(
      subject: 'math',
      unitRef: 'g3v1-u2',
      stage: 'primary',
      grade: 3,
      volume: 1,
      schemaVersion: 1,
      createdAt: DateTime.utc(2026, 12, 11),
      publishedItems: items,
      assets: assets,
      historicVersions: history,
      prev: prev,
      registry: registry,
    );

void main() {
  test('首版：版本 1、无 prev、顺序稳定、包标识正确', () {
    final m = build([item(2), item(1)]);
    expect(m.packageId, 'math/g3v1-u2');
    expect(m.version, 1);
    expect(m.prev, isNull);
    expect(m.items.map((e) => e.itemId).toList(),
        ['math.g3.v1.u02.i002', 'math.g3.v1.u02.i001']);
  });

  test('摘要稳定：同输入同摘要，题目变化则变化', () {
    final a = build([item(1), item(2)]);
    final b = build([item(1), item(2)]);
    expect(a.digest, b.digest);
    final changed = item(2)..['difficulty'] = 2;
    expect(build([item(1), changed]).digest, isNot(a.digest));
  });

  test('版本号取历史最大值加 1，回滚撤回的版本号不复用', () {
    final m = build([item(1)], history: [1, 2, 3], prev: 2);
    expect(m.version, 4);
    expect(m.prev, 2);
    expect(nextVersion(const []), 1);
  });

  test('非 published 题不得入包', () {
    expect(
      () => build([item(1), item(2, status: 'draft')]),
      throwsA(isA<ContentException>()
          .having((e) => e.code, 'code', ContentError.notPublished)),
    );
  });

  test('缺真人审核记录的已发布题不得入包', () {
    final q = item(1)..remove('review');
    expect(() => build([q]),
        throwsA(isA<ContentException>().having((e) => e.code, 'code', ContentError.notPublished)));
  });

  test('引用资源缺失则组装失败', () {
    expect(
      () => build([item(1, image: 'img.a')]),
      throwsA(isA<ContentException>()
          .having((e) => e.code, 'code', anyOf(ContentError.notPublished, ContentError.integrityFailed))),
    );
  });

  test('资源入清单并按 ID 排序', () {
    final assets = {
      'img.b': AssetFile('img.b', 'image', 3, sha256Hex([1, 2, 3]), 'assets/b.png'),
      'img.a': AssetFile('img.a', 'image', 2, sha256Hex([4, 5]), 'assets/a.png'),
    };
    final m = build([item(1, image: 'img.b'), item(2, image: 'img.a')], assets: assets);
    expect(m.assets.map((e) => e.assetId).toList(), ['img.a', 'img.b']);
  });

  test('客户端校验：全部一致通过，篡改则 integrityFailed', () {
    final q = item(1, image: 'img.a');
    final bytes = [4, 5];
    final assets = {
      'img.a': AssetFile('img.a', 'image', 2, sha256Hex(bytes), 'assets/a.png'),
    };
    final m = build([q], assets: assets);
    List<int> readItem(String p) => utf8.encode(canonicalJson(q));
    verifyManifest(m, readItem: readItem, readAsset: (_) => bytes);
    expect(
      () => verifyManifest(m, readItem: readItem, readAsset: (_) => [9, 9]),
      throwsA(isA<ContentException>()
          .having((e) => e.code, 'code', ContentError.integrityFailed)),
    );
  });

  test('客户端不支持的 schemaVersion → schemaUnsupported', () {
    final m = build([item(1)]);
    expect(
      () => verifyManifest(m,
          readItem: (_) => const [], readAsset: (_) => const [], supportedSchemaVersion: 0),
      throwsA(isA<ContentException>()
          .having((e) => e.code, 'code', ContentError.schemaUnsupported)),
    );
  });
}
