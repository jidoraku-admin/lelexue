/// 各科内容包读取（S-26-c，接口见 docs/architecture/shared/content-package.md 第 5、6 节）。
///
/// 纯 Dart、无 IO：传输与本地存储由调用方注入。客户端流程：
/// `getLatest` → 与本地版本比较（以发布指针为准，不比大小）→ 下载 → [verifyManifest]
/// → 原子替换；任一步失败保留旧版。
library content_reader;

import 'dart:convert';

import '../question/question_validator.dart';
import 'content_package.dart';

/// 内容包传输（下载地址由部署环境拼接，本接口只按包与路径取字节）。
abstract class ContentTransport {
  Future<Manifest> getLatest(String packageId);
  Future<List<int>> fetchItem(String packageId, int version, String path);
  Future<List<int>> fetchAsset(String packageId, int version, String path);
}

/// 本地已落盘的内容包。[replace] 必须原子：要么全部换新，要么保持旧版。
abstract class ContentStore {
  Manifest? current(String packageId);
  Future<void> replace(
    Manifest manifest,
    Map<String, List<int>> items,
    Map<String, List<int>> assets,
  );
  List<int>? readItem(String packageId, String path);
  List<int>? readAsset(String packageId, String path);
}

/// 内存实现，供测试与无持久化场景。
class MemoryContentStore implements ContentStore {
  final Map<String, Manifest> _m = {};
  final Map<String, Map<String, List<int>>> _items = {};
  final Map<String, Map<String, List<int>>> _assets = {};

  @override
  Manifest? current(String packageId) => _m[packageId];

  @override
  Future<void> replace(Manifest manifest, Map<String, List<int>> items,
      Map<String, List<int>> assets) async {
    final id = manifest.packageId;
    _items[id] = Map.of(items);
    _assets[id] = Map.of(assets);
    _m[id] = manifest;
  }

  @override
  List<int>? readItem(String packageId, String path) => _items[packageId]?[path];

  @override
  List<int>? readAsset(String packageId, String path) => _assets[packageId]?[path];
}

enum SyncOutcome { upToDate, updated, keptOld }

class SyncResult {
  const SyncResult(this.outcome, this.version, [this.error]);
  final SyncOutcome outcome;

  /// 同步后本地生效的版本；本地从未有包且失败时为 null。
  final int? version;
  final ContentException? error;
}

/// 各学科只读适配（第 6 节）：学科库按出题顺序给出已发布题快照与资源表，
/// 内容服务不直连学科库表。
abstract class SubjectPublishedReader {
  String get subject;
  List<Map<String, dynamic>> publishedItems(String unitRef);
  Map<String, AssetFile> assets(String unitRef);
}

/// 用学科适配器组装待发布包（服务端侧入口）。
Manifest assembleFromSubject(
  SubjectPublishedReader reader, {
  required String unitRef,
  required String stage,
  required int grade,
  required int volume,
  required int schemaVersion,
  required DateTime createdAt,
  Iterable<int> historicVersions = const [],
  int? prev,
  String? minClientVersion,
  ItemTypeRegistry? registry,
}) =>
    assemble(
      subject: reader.subject,
      unitRef: unitRef,
      stage: stage,
      grade: grade,
      volume: volume,
      schemaVersion: schemaVersion,
      createdAt: createdAt,
      publishedItems: reader.publishedItems(unitRef),
      assets: reader.assets(unitRef),
      historicVersions: historicVersions,
      prev: prev,
      minClientVersion: minClientVersion,
      registry: registry,
    );

class ContentReader {
  ContentReader(this.transport, this.store, {this.supportedSchemaVersion = 1});
  final ContentTransport transport;
  final ContentStore store;
  final int supportedSchemaVersion;

  /// 进入单元时调用。版本号与本地不同即替换（回滚到更低版本同样替换）。
  Future<SyncResult> sync(String packageId) async {
    final local = store.current(packageId);
    try {
      final m = await transport.getLatest(packageId);
      if (local != null && local.version == m.version && local.digest == m.digest) {
        return SyncResult(SyncOutcome.upToDate, local.version);
      }
      final items = <String, List<int>>{};
      final assets = <String, List<int>>{};
      for (final i in m.items) {
        items[i.path] = await transport.fetchItem(packageId, m.version, i.path);
      }
      for (final a in m.assets) {
        assets[a.path] = await transport.fetchAsset(packageId, m.version, a.path);
      }
      verifyManifest(
        m,
        readItem: (p) => items[p] ?? const [],
        readAsset: (p) => assets[p] ?? const [],
        supportedSchemaVersion: supportedSchemaVersion,
      );
      await store.replace(m, items, assets);
      return SyncResult(SyncOutcome.updated, m.version);
    } on ContentException catch (e) {
      return SyncResult(SyncOutcome.keptOld, local?.version, e);
    } catch (e) {
      // 网络等失败：保留旧版，不向学生暴露异常。
      return SyncResult(SyncOutcome.keptOld, local?.version,
          ContentException(ContentError.notFound, '同步失败：$e'));
    }
  }

  /// 读取本地包内全部题目（按清单顺序）；无本地包返回空表。
  List<Map<String, dynamic>> readQuestions(String packageId) {
    final m = store.current(packageId);
    if (m == null) return const [];
    final out = <Map<String, dynamic>>[];
    for (final i in m.items) {
      final b = store.readItem(packageId, i.path);
      if (b == null) continue;
      out.add(jsonDecode(utf8.decode(b)) as Map<String, dynamic>);
    }
    return out;
  }
}
