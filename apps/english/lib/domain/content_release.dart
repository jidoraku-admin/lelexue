/// 内容版本与发布（WBS 1.5，英语-05）：预览、发布、回滚，只影响新学。
///
/// - 预览：只做整体校验（1.4），不产生版本。
/// - 发布：校验通过才生成新版本并设为当前版本。
/// - 回滚：把当前版本指回历史版本，不删除任何版本。
/// - 只影响新学：已开始学习的学生固定在其开始时的版本（[ContentReleaseStore.pinFor]），
///   发布与回滚只改变尚未固定学生看到的版本。
/// 二人确认、来源记录属 1.6，覆盖率门槛（1.8）见 [coverageIssues]：未映射项标红，未达标不发布。
library;

import 'content_entry.dart';
import 'content_validation.dart';
import 'coverage_audit.dart';

class ContentRelease {
  const ContentRelease(this.version, this.entries, this.publishedAt, this.note);
  final int version;
  final List<ContentEntry> entries;
  final DateTime publishedAt;
  final String note;
}

class PublishResult {
  const PublishResult.ok(ContentRelease this.release) : issues = const [];
  const PublishResult.rejected(this.issues) : release = null;
  final ContentRelease? release;
  final List<ContentIssue> issues;
  bool get ok => release != null;
}

class ContentReleaseStore {
  ContentReleaseStore();

  /// 从备份恢复（24.3）：历史、当前版本与学生固定版本原样还原。
  ContentReleaseStore.restored(
    List<ContentRelease> history,
    int? current,
    Map<String, int> pins,
  ) {
    _history.addAll(history);
    _current = current;
    _pins.addAll(pins);
  }

  final List<ContentRelease> _history = [];
  int? _current;
  final Map<String, int> _pins = {};

  int? get currentVersion => _current;
  Map<String, int> get pins => Map.unmodifiable(_pins);

  List<ContentRelease> get history => List.unmodifiable(_history);
  ContentRelease? get current =>
      _current == null ? null : _history[_current! - 1];

  /// 预览：返回校验问题，空表示可发布。
  List<ContentIssue> preview(List<ContentEntry> draft) =>
      validateContent(draft);

  /// 覆盖率门槛（WBS 1.8）：每个未映射的词汇、句型生成一条红色问题。
  static List<ContentIssue> coverageIssues(Iterable<CoverageReport> reports) =>
      [
        for (final r in reports) ...[
          for (final w in r.uncoveredWords)
            ContentIssue(EntryKind.word, '', r.unit, '词汇未映射到关卡：$w'),
          for (final s in r.uncoveredSentences)
            ContentIssue(EntryKind.sentence, '', r.unit, '句型未映射到关卡：$s'),
        ],
      ];

  PublishResult publish(
    List<ContentEntry> draft,
    DateTime at, {
    String note = '',
    Iterable<CoverageReport> coverage = const [],
  }) {
    final issues = [...validateContent(draft), ...coverageIssues(coverage)];
    if (issues.isNotEmpty) return PublishResult.rejected(issues);
    final r = ContentRelease(
      _history.length + 1,
      List.unmodifiable(draft),
      at,
      note,
    );
    _history.add(r);
    _current = r.version;
    return PublishResult.ok(r);
  }

  /// 回滚到已存在的历史版本；版本不存在返回 false。
  bool rollback(int version) {
    if (version < 1 || version > _history.length) return false;
    _current = version;
    return true;
  }

  /// 学生开始学习时固定版本；已固定的不再变化。无已发布版本时返回 null。
  ContentRelease? pinFor(String studentId) {
    final pinned = _pins[studentId];
    if (pinned != null) return _history[pinned - 1];
    final c = current;
    if (c == null) return null;
    _pins[studentId] = c.version;
    return c;
  }
}
