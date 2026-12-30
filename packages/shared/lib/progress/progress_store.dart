/// 学习进度存取接口（S-38-b）。依据 docs/architecture/shared/progress-store.md。
///
/// 共通只提供 UserId 键与存取接口，进度内容与存放位置由各科负责（决定 0031 第 1 条）。
library progress_store;

import 'dart:convert';

import '../core/core.dart';

/// 进度键：`<subject>.<userId>.<scope>`。
class ProgressKey {
  /// 校验规范第 2 节约束，违反抛 [ArgumentError]。
  ProgressKey({
    required this.subject,
    required this.userId,
    required this.scope,
  }) {
    if (!_scopePattern.hasMatch(scope)) {
      throw ArgumentError.value(
        scope,
        'scope',
        'scope must match [a-z0-9._-]+',
      );
    }
    if (scope.contains(userId.value) || scope.contains(encodeUserId(userId))) {
      throw ArgumentError.value(
        scope,
        'scope',
        'scope must not contain the user id',
      );
    }
  }

  final SubjectCode subject;
  final UserId userId;
  final String scope;

  static final RegExp _scopePattern = RegExp(r'^[a-z0-9._-]+$');

  /// UserId 中的 `.`、`%`、空白与非 ASCII 可见字符按 UTF-8 字节做 `%XX` 编码。
  static String encodeUserId(UserId userId) {
    final out = StringBuffer();
    for (final byte in utf8.encode(userId.value)) {
      final plain = byte > 0x20 && byte < 0x7F && byte != 0x2E && byte != 0x25;
      if (plain) {
        out.writeCharCode(byte);
      } else {
        out.write('%${byte.toRadixString(16).toUpperCase().padLeft(2, '0')}');
      }
    }
    return out.toString();
  }

  /// 序列化为 `<subject>.<userId>.<scope>`。
  String get value => '${subject.wireName}.${encodeUserId(userId)}.$scope';

  @override
  bool operator ==(Object other) =>
      other is ProgressKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ProgressKey($value)';
}

/// 学科进度存储：底层由各科提供，共通只定义键与接口。
abstract interface class ProgressStorage {
  /// 读取；不存在返回 null。
  Future<String?> read(ProgressKey key);

  /// 写入（覆盖）。value 为学科自己序列化的 JSON 字符串。
  Future<void> write(ProgressKey key, String value);

  /// 删除该键；键不存在也视为成功。
  Future<void> remove(ProgressKey key);
}

/// 内存实现，供测试与开发构建使用。
class InMemoryProgressStorage implements ProgressStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(ProgressKey key) async => _data[key.value];

  @override
  Future<void> write(ProgressKey key, String value) async =>
      _data[key.value] = value;

  @override
  Future<void> remove(ProgressKey key) async => _data.remove(key.value);
}

/// 旧键迁移辅助（规范第 4 节）。
///
/// [legacyRead]/[legacyRemove] 由学科提供，操作未带 UserId 的旧键。
/// 返回 true 表示本次完成了迁移。先复制并校验，成功后才写标记并删除旧键。
Future<bool> migrateLegacyProgress({
  required ProgressStorage storage,
  required SubjectCode subject,
  required UserId userId,
  required String scope,
  required Future<String?> Function() legacyRead,
  required Future<void> Function() legacyRemove,
}) async {
  final marker = ProgressKey(
    subject: subject,
    userId: userId,
    scope: 'migrated',
  );
  final target = ProgressKey(subject: subject, userId: userId, scope: scope);
  if (await storage.read(marker) != null) return false;
  if (await storage.read(target) != null) return false;
  final legacy = await legacyRead();
  if (legacy == null) return false;
  try {
    await storage.write(target, legacy);
    if (await storage.read(target) != legacy) return false;
    await storage.write(marker, '1');
  } catch (_) {
    return false; // 复制失败不删旧键，下次登录重试
  }
  await legacyRemove();
  return true;
}
