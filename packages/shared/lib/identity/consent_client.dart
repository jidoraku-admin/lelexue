/// 监护人同意提交客户端（S-74-h）：POST /api/identity/parents/{parentId}/students/{studentId}/consent。
/// 不绑定网络库，由平台侧注入 [ConsentHttpPost]；口令只在提交时传出，不缓存、不写日志。
/// 文书版本号随请求带上，服务端记入同意表 text_version 列。
library consent_client;

import 'dart:convert';

typedef ConsentHttpPost = Future<({int status, String body})> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

class ConsentClient {
  ConsentClient({
    required this.baseUrl,
    required this.httpPost,
    this.extraHeaders = const {},
  });

  final Uri baseUrl;
  final ConsentHttpPost httpPost;
  final Map<String, String> extraHeaders;

  /// 返回 null 表示成功，否则为可直接展示的错误文字（不含口令）。
  Future<String?> submit({
    required String parentId,
    required String studentId,
    required String purpose,
    required bool granted,
    required String password,
    required String textVersion,
  }) async {
    final base = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    try {
      final r = await httpPost(
        baseUrl.replace(
          path: '$base/api/identity/parents/${Uri.encodeComponent(parentId)}'
              '/students/${Uri.encodeComponent(studentId)}/consent',
        ),
        {...extraHeaders, 'Content-Type': 'application/json'},
        jsonEncode({
          'purpose': purpose,
          'granted': granted,
          'password': password,
          'textVersion': textVersion,
        }),
      );
      if (r.status == 200 || r.status == 201) return null;
      if (r.status == 401 || r.status == 403) return '口令不对，请重试';
      if (r.status == 400) return '提交内容有误，请检查后重试';
      return '暂时无法提交，请稍后再试';
    } catch (_) {
      return '网络不通，请稍后再试';
    }
  }
}
