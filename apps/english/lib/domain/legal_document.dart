import 'dart:convert';

/// 隐私政策与用户协议文档（WBS 19.1）。
/// 正文只来自法务已审版本；未标记 reviewed 或正文为空时，页面不展示任何条款。
class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.version,
    required this.reviewed,
    required this.body,
    this.draft = false,
  });

  final String title;
  final String version;
  final bool reviewed;
  final String body;

  /// 英语泳道自行起草、尚待法务复核的草稿；页面须标注，正式上线前必须复核。
  final bool draft;

  /// 仅当法务已审、版本号与正文均非空时才可展示。
  bool get publishable =>
      reviewed && version.trim().isNotEmpty && body.trim().isNotEmpty;

  /// 可在页面展示：法务已审，或带版本与正文的草稿（草稿必须标注）。
  bool get displayable =>
      publishable ||
      (draft && version.trim().isNotEmpty && body.trim().isNotEmpty);

  factory LegalDocument.fromJson(Map<String, dynamic> j) => LegalDocument(
    title: (j['title'] as String?) ?? '',
    version: (j['version'] as String?) ?? '',
    reviewed: (j['reviewed'] as bool?) ?? false,
    body: (j['body'] as String?) ?? '',
    draft: (j['draft'] as bool?) ?? false,
  );

  factory LegalDocument.parse(String source) =>
      LegalDocument.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
