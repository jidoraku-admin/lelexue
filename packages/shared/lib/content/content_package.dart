/// 内容包组装与版本（S-26-b，接口见 docs/architecture/shared/content-package.md v0.3）。
///
/// 纯 Dart、无 IO：输入为学科库已发布题的快照与资源清单，输出不可变的 [Manifest]。
/// 存储、下载分发、发布指针持久化不在本文件范围（S-26-c 起接入）。
library content_package;

import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

import '../question/question_validator.dart';

/// 内容包错误码（接口定义第 4 节）。
enum ContentError { notFound, notPublished, integrityFailed, schemaUnsupported }

class ContentException implements Exception {
  ContentException(this.code, this.message, [this.issues = const []]);
  final ContentError code;
  final String message;
  final List<String> issues;
  @override
  String toString() => 'ContentException($code): $message ${issues.join('; ')}';
}

/// 规范化 JSON：键递归排序、无多余空白，用于稳定摘要。
String canonicalJson(Object? v) {
  Object? norm(Object? x) {
    if (x is Map) {
      final keys = x.keys.map((k) => k.toString()).toList()..sort();
      return {for (final k in keys) k: norm(x[k])};
    }
    if (x is List) return [for (final e in x) norm(e)];
    return x;
  }

  return jsonEncode(norm(v));
}

String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

class ItemEntry {
  const ItemEntry(this.itemId, this.version, this.path, this.sha256);
  final String itemId;
  final int version;
  final String path;
  final String sha256;
  Map<String, dynamic> toJson() =>
      {'itemId': itemId, 'version': version, 'path': path, 'sha256': sha256};
}

class AssetEntry {
  const AssetEntry(this.assetId, this.kind, this.bytes, this.sha256, this.path);
  final String assetId;
  final String kind; // audio | image | video | data
  final int bytes;
  final String sha256;
  final String path;
  Map<String, dynamic> toJson() => {
        'assetId': assetId,
        'kind': kind,
        'bytes': bytes,
        'sha256': sha256,
        'path': path,
      };
}

class Manifest {
  const Manifest({
    required this.packageId,
    required this.version,
    required this.subject,
    required this.stage,
    required this.grade,
    required this.volume,
    required this.unitRef,
    required this.schemaVersion,
    required this.createdAt,
    required this.items,
    required this.assets,
    required this.digest,
    this.minClientVersion,
    this.prev,
  });

  final String packageId;
  final int version;
  final String subject;
  final String stage;
  final int grade;
  final int volume;
  final String unitRef;
  final int schemaVersion;
  final DateTime createdAt;
  final String? minClientVersion;
  final List<ItemEntry> items;
  final List<AssetEntry> assets;
  final int? prev;
  final String digest;

  Map<String, dynamic> toJson() => {
        'packageId': packageId,
        'version': version,
        'subject': subject,
        'stage': stage,
        'grade': grade,
        'volume': volume,
        'unitRef': unitRef,
        'schemaVersion': schemaVersion,
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (minClientVersion != null) 'minClientVersion': minClientVersion,
        'items': [for (final i in items) i.toJson()],
        'assets': [for (final a in assets) a.toJson()],
        if (prev != null) 'prev': prev,
        'digest': digest,
      };
}

/// 资源文件信息（由学科资源清单提供，含已算好的摘要）。
class AssetFile {
  const AssetFile(this.assetId, this.kind, this.bytes, this.sha256, this.path);
  final String assetId;
  final String kind;
  final int bytes;
  final String sha256;
  final String path;
}

/// 摘要 = 对 items 与 assets 规范化 JSON 的 SHA-256（接口定义第 3 节）。
String computeDigest(List<ItemEntry> items, List<AssetEntry> assets) =>
    sha256Hex(utf8.encode(canonicalJson({
      'items': [for (final i in items) i.toJson()],
      'assets': [for (final a in assets) a.toJson()],
    })));

String packageIdOf(String subject, String unitRef) => '$subject/$unitRef';

/// 新版本号 = 历史最大值 + 1，不复用已撤回版本号（第 5 节）。
int nextVersion(Iterable<int> historicVersions) => historicVersions.isEmpty
    ? 1
    : historicVersions.reduce((a, b) => a > b ? a : b) + 1;

/// 题目引用的资源 ID（stem、explanation、options 中的 audio/image）。
Set<String> referencedAssetIds(Map<String, dynamic> q) {
  final ids = <String>{};
  void take(Object? c) {
    if (c is! Map) return;
    for (final f in const ['audio', 'image']) {
      final v = c[f];
      if (v is String) ids.add(v);
    }
  }

  take(q['stem']);
  take(q['explanation']);
  final options = q['options'];
  if (options is List) options.forEach(take);
  return ids;
}

/// 组装待发布包（Content.assemble）。
///
/// - [publishedItems]：学科库按**出题顺序**给出的题目快照；只收 `status=published`
///   且通过单题校验（含真人审核 V14 与资源 V11）的题，其余抛 [ContentException]
///   （[ContentError.notPublished]），不静默丢弃。
/// - [assets]：资源 ID → 文件信息；题目引用的资源缺失则抛 [ContentException]
///   （[ContentError.integrityFailed]）。
/// - [historicVersions]：该包已出现过的全部版本号（含已撤回）；[prev] 为当前生效版本。
Manifest assemble({
  required String subject,
  required String unitRef,
  required String stage,
  required int grade,
  required int volume,
  required int schemaVersion,
  required DateTime createdAt,
  required List<Map<String, dynamic>> publishedItems,
  required Map<String, AssetFile> assets,
  Iterable<int> historicVersions = const [],
  int? prev,
  String? minClientVersion,
  ItemTypeRegistry? registry,
}) {
  final problems = <String>[];
  final used = <String>{};
  final entries = <ItemEntry>[];
  final seen = <String>{};

  for (final q in publishedItems) {
    final id = '${q['id']}';
    if (q['status'] != 'published') {
      problems.add('$id: 状态为 ${q['status']}，不得入包');
      continue;
    }
    if (q['subject'] != subject) {
      problems.add('$id: 学科 ${q['subject']} 与包学科 $subject 不一致');
      continue;
    }
    final issues =
        validateQuestion(q, registry: registry, assetIds: assets.keys.toSet());
    if (issues.isNotEmpty) {
      problems.add('$id: ${issues.join(' | ')}');
      continue;
    }
    final version = q['version'] as int;
    if (!seen.add('$id@$version')) {
      problems.add('$id: 重复入包 (itemId, version)');
      continue;
    }
    used.addAll(referencedAssetIds(q));
    entries.add(ItemEntry(id, version, 'items/$id.v$version.json',
        sha256Hex(utf8.encode(canonicalJson(q)))));
  }
  if (problems.isNotEmpty) {
    throw ContentException(ContentError.notPublished, '组装失败，未发布', problems);
  }

  final assetEntries = <AssetEntry>[];
  for (final id in (used.toList()..sort())) {
    final f = assets[id];
    if (f == null) {
      problems.add('资源缺失：$id');
      continue;
    }
    assetEntries.add(AssetEntry(f.assetId, f.kind, f.bytes, f.sha256, f.path));
  }
  if (problems.isNotEmpty) {
    throw ContentException(ContentError.integrityFailed, '组装失败，资源缺失', problems);
  }

  return Manifest(
    packageId: packageIdOf(subject, unitRef),
    version: nextVersion(historicVersions),
    subject: subject,
    stage: stage,
    grade: grade,
    volume: volume,
    unitRef: unitRef,
    schemaVersion: schemaVersion,
    createdAt: createdAt,
    minClientVersion: minClientVersion,
    items: entries,
    assets: assetEntries,
    prev: prev,
    digest: computeDigest(entries, assetEntries),
  );
}

/// 客户端校验：摘要与逐项 sha256 全部一致才通过；否则抛
/// [ContentError.integrityFailed]，调用方保留旧版（第 3 节第 4 条）。
///
/// [readItem] / [readAsset] 按清单 path 返回已下载的字节。
void verifyManifest(
  Manifest m, {
  required List<int> Function(String path) readItem,
  required List<int> Function(String path) readAsset,
  int supportedSchemaVersion = 1,
}) {
  if (m.schemaVersion > supportedSchemaVersion) {
    throw ContentException(ContentError.schemaUnsupported,
        '题目模型版本 ${m.schemaVersion} 高于客户端支持的 $supportedSchemaVersion');
  }
  final bad = <String>[];
  if (computeDigest(m.items, m.assets) != m.digest) bad.add('清单摘要不一致');
  for (final i in m.items) {
    if (sha256Hex(readItem(i.path)) != i.sha256) bad.add('题目摘要不一致：${i.path}');
  }
  for (final a in m.assets) {
    final b = readAsset(a.path);
    if (b.length != a.bytes || sha256Hex(b) != a.sha256) {
      bad.add('资源不一致：${a.path}');
    }
  }
  if (bad.isNotEmpty) {
    throw ContentException(ContentError.integrityFailed, '校验失败，保留旧版', bad);
  }
}
