/// 数据库迁移与备份（WBS 24.3，英语-98）：英语数据独立存储，迁移演练。
///
/// - 独立存储：所有英语键以 [kEnglishStoragePrefix] 开头，备份只含英语数据，
///   不含其他学科或共享服务的任何键。
/// - 备份：内容发布历史、当前版本、学生固定版本导出为带格式版本与校验和的文本。
/// - 迁移演练：[rehearseMigration] 备份、恢复、再比对，不一致或校验失败即报告。
/// 学生个人信息不进入备份内容（只含学生编号到版本号的映射）。
library;

import 'dart:convert';

import 'content_entry.dart';
import 'content_release.dart';

const String kEnglishStoragePrefix = 'english.';
const int kBackupFormat = 1;

/// 是否属于英语独立存储的键。
bool isEnglishStorageKey(String key) => key.startsWith(kEnglishStoragePrefix);

/// 简单校验和（FNV-1a 32 位），用于发现备份损坏。
int _checksum(String s) {
  var h = 0x811c9dc5;
  for (final u in utf8.encode(s)) {
    h ^= u;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}

Map<String, dynamic> _releaseJson(ContentRelease r) => {
  'version': r.version,
  'publishedAt': r.publishedAt.toIso8601String(),
  'note': r.note,
  'entries': [
    for (final e in r.entries) {'kind': e.kind.name, 'fields': e.fields},
  ],
};

/// 导出备份文本。
String exportBackup(ContentReleaseStore store) {
  final body = jsonEncode({
    'format': kBackupFormat,
    'current': store.currentVersion,
    'pins': store.pins,
    'releases': [for (final r in store.history) _releaseJson(r)],
  });
  return jsonEncode({'checksum': _checksum(body), 'body': body});
}

class BackupResult {
  const BackupResult.ok(ContentReleaseStore this.store) : error = null;
  const BackupResult.failed(String this.error) : store = null;
  final ContentReleaseStore? store;
  final String? error;
  bool get ok => store != null;
}

/// 从备份文本恢复；格式不符、校验和不符、数据不完整都返回失败，不抛错。
BackupResult restoreBackup(String text) {
  try {
    final outer = jsonDecode(text) as Map<String, dynamic>;
    final body = outer['body'] as String;
    if (outer['checksum'] != _checksum(body)) {
      return const BackupResult.failed('校验和不符，备份可能已损坏');
    }
    final m = jsonDecode(body) as Map<String, dynamic>;
    if (m['format'] != kBackupFormat) {
      return BackupResult.failed('不支持的备份格式 ${m['format']}');
    }
    final releases = <ContentRelease>[
      for (final raw in m['releases'] as List)
        ContentRelease(
          (raw['version'] as num).toInt(),
          [
            for (final e in raw['entries'] as List)
              ContentEntry(
                EntryKind.values.byName(e['kind'] as String),
                Map<String, String>.from(e['fields'] as Map),
              ),
          ],
          DateTime.parse(raw['publishedAt'] as String),
          raw['note'] as String,
        ),
    ];
    for (var i = 0; i < releases.length; i++) {
      if (releases[i].version != i + 1) {
        return const BackupResult.failed('版本号不连续');
      }
    }
    final current = (m['current'] as num?)?.toInt();
    if (current != null && (current < 1 || current > releases.length)) {
      return const BackupResult.failed('当前版本不在历史中');
    }
    final pins = Map<String, int>.from(m['pins'] as Map);
    if (pins.values.any((v) => v < 1 || v > releases.length)) {
      return const BackupResult.failed('学生固定版本不在历史中');
    }
    return BackupResult.ok(
      ContentReleaseStore.restored(releases, current, pins),
    );
  } catch (e) {
    return BackupResult.failed('备份无法解析：$e');
  }
}

/// 迁移演练：备份 → 恢复 → 比对。返回问题列表，空表示演练通过。
List<String> rehearseMigration(ContentReleaseStore source) {
  final r = restoreBackup(exportBackup(source));
  if (!r.ok) return [r.error!];
  final t = r.store!;
  final issues = <String>[];
  if (t.history.length != source.history.length) {
    issues.add('版本数不一致');
  } else {
    for (var i = 0; i < t.history.length; i++) {
      final a = t.history[i], b = source.history[i];
      if (a.note != b.note ||
          a.publishedAt != b.publishedAt ||
          a.entries.length != b.entries.length) {
        issues.add('版本 ${a.version} 内容不一致');
        continue;
      }
      for (var j = 0; j < a.entries.length; j++) {
        if (a.entries[j].kind != b.entries[j].kind ||
            jsonEncode(a.entries[j].fields) !=
                jsonEncode(b.entries[j].fields)) {
          issues.add('版本 ${a.version} 第 ${j + 1} 条不一致');
        }
      }
    }
  }
  if (t.currentVersion != source.currentVersion) issues.add('当前版本不一致');
  if (jsonEncode(t.pins) != jsonEncode(source.pins)) {
    issues.add('学生固定版本不一致');
  }
  return issues;
}
