import 'dart:convert';

/// 隐私政策与用户协议文档（WBS 19.1）。
/// 正文只来自法务已审版本；未标记 reviewed 或正文为空时，页面不展示任何条款。
class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.version,
    required this.reviewed,
    required this.body,
  });

  final String title;
  final String version;
  final bool reviewed;
  final String body;

  /// 仅当法务已审、版本号与正文均非空时才可展示。
  bool get publishable =>
      reviewed && version.trim().isNotEmpty && body.trim().isNotEmpty;

  factory LegalDocument.fromJson(Map<String, dynamic> j) => LegalDocument(
        title: (j['title'] as String?) ?? '',
        version: (j['version'] as String?) ?? '',
        reviewed: (j['reviewed'] as bool?) ?? false,
        body: (j['body'] as String?) ?? '',
      );

  factory LegalDocument.parse(String source) =>
      LegalDocument.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
