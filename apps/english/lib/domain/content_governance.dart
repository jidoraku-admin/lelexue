/// 内容权限与来源（WBS 1.6，英语-06）：录入与发布分开，二人确认，来源记录。
///
/// - 角色：录入员只能录入；发布员只能确认发布。
/// - 发布：由录入员提交申请，另一名发布员确认后才真正发布（1.5 的 [ContentReleaseStore]）；
///   申请人与确认人不得为同一人。
/// - 来源：每条数据须记录来源与录入人，缺失则不能提交申请。
library;

import 'content_entry.dart';
import 'content_release.dart';
import 'content_validation.dart';

enum ContentRole { editor, publisher }

/// 一条数据的来源记录，键为条目 `id` 字段。
class SourceRecord {
  const SourceRecord(this.entryId, this.source, this.editorId);
  final String entryId;
  final String source;
  final String editorId;
}

class PublishRequest {
  PublishRequest._(this.id, this.draft, this.requesterId, this.note);
  final int id;
  final List<ContentEntry> draft;
  final String requesterId;
  final String note;
  String? approverId;
  bool get approved => approverId != null;
}

enum GovernanceError {
  noPermission,
  missingSource,
  sameApprover,
  unknownRequest,
  alreadyApproved,
  rejectedByValidation,
}

class GovernanceResult<T> {
  const GovernanceResult.ok(this.value) : error = null;
  const GovernanceResult.fail(this.error) : value = null;
  final T? value;
  final GovernanceError? error;
  bool get ok => error == null;
}

class ContentGovernance {
  ContentGovernance(this.store);
  final ContentReleaseStore store;

  final Map<String, ContentRole> _roles = {};
  final Map<String, SourceRecord> _sources = {};
  final List<PublishRequest> _requests = [];

  void assignRole(String userId, ContentRole role) => _roles[userId] = role;
  ContentRole? roleOf(String userId) => _roles[userId];
  SourceRecord? sourceOf(String entryId) => _sources[entryId];
  List<PublishRequest> get requests => List.unmodifiable(_requests);

  /// 录入员记录来源；非录入员返回 noPermission，空白来源返回 missingSource。
  GovernanceError? recordSource(String userId, String entryId, String source) {
    if (_roles[userId] != ContentRole.editor) {
      return GovernanceError.noPermission;
    }
    if (entryId.trim().isEmpty || source.trim().isEmpty) {
      return GovernanceError.missingSource;
    }
    _sources[entryId] = SourceRecord(entryId, source.trim(), userId);
    return null;
  }

  /// 缺少来源记录的条目 id。
  List<String> missingSources(List<ContentEntry> draft) => [
    for (final e in draft)
      if (!_sources.containsKey(e.fields['id'] ?? '')) e.fields['id'] ?? '',
  ];

  /// 录入员提交发布申请；校验与来源不全则拒绝。
  GovernanceResult<PublishRequest> requestPublish(
    String userId,
    List<ContentEntry> draft, {
    String note = '',
  }) {
    if (_roles[userId] != ContentRole.editor) {
      return const GovernanceResult.fail(GovernanceError.noPermission);
    }
    if (validateContent(draft).isNotEmpty) {
      return const GovernanceResult.fail(GovernanceError.rejectedByValidation);
    }
    if (missingSources(draft).isNotEmpty) {
      return const GovernanceResult.fail(GovernanceError.missingSource);
    }
    final r = PublishRequest._(
      _requests.length + 1,
      List.unmodifiable(draft),
      userId,
      note,
    );
    _requests.add(r);
    return GovernanceResult.ok(r);
  }

  /// 另一名发布员确认后才发布。
  GovernanceResult<ContentRelease> approve(
    String userId,
    int requestId,
    DateTime at,
  ) {
    if (_roles[userId] != ContentRole.publisher) {
      return const GovernanceResult.fail(GovernanceError.noPermission);
    }
    if (requestId < 1 || requestId > _requests.length) {
      return const GovernanceResult.fail(GovernanceError.unknownRequest);
    }
    final req = _requests[requestId - 1];
    if (req.approved) {
      return const GovernanceResult.fail(GovernanceError.alreadyApproved);
    }
    if (req.requesterId == userId) {
      return const GovernanceResult.fail(GovernanceError.sameApprover);
    }
    final res = store.publish(req.draft, at, note: req.note);
    if (!res.ok) {
      return const GovernanceResult.fail(GovernanceError.rejectedByValidation);
    }
    req.approverId = userId;
    return GovernanceResult.ok(res.release!);
  }
}
