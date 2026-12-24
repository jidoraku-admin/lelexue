/// 生产用 FeedbackClient：走 Identity 的 POST /api/identity/feedback（S-72-a，docs/architecture/shared/feedback.md 第 2 节）。
/// 不绑定网络库：由平台侧注入 [FeedbackHttpPost]；会话令牌由 [sessionToken] 提供，身份由服务端按会话判定。
library identity_feedback_client;

import 'dart:convert';

import 'feedback_models.dart';

typedef FeedbackHttpPost = Future<({int status, String body})> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

class IdentityFeedbackClient implements FeedbackClient {
  IdentityFeedbackClient({
    required this.baseUrl,
    required this.httpPost,
    required this.sessionToken,
    this.extraHeaders = const {},
  });

  final Uri baseUrl;
  final FeedbackHttpPost httpPost;
  final String? Function() sessionToken;
  final Map<String, String> extraHeaders;

  /// 客户端字段到服务端小驼峰 JSON（recentOps 为 {type,option}，role 不上传）。
  static Map<String, Object?> toWire(FeedbackSubmission s) {
    final j = s.toJson();
    final ops = <Map<String, String?>>[
      for (final o in s.context.recentOps)
        {
          'type': o.contains(':') ? o.substring(0, o.indexOf(':')) : o,
          'option': o.contains(':') ? o.substring(o.indexOf(':') + 1) : null,
        },
    ];
    final m = <String, Object?>{
      'targetKind': j['target_kind'],
      'subject': j['subject'],
      'unit': j['unit'],
      'lesson': j['lesson'],
      'targetId': j['target_id'],
      'positionSec': j['position_sec'],
      'kind': j['kind'],
      'wrongTarget': j['wrong_target'],
      'wrongKind': j['wrong_kind'],
      'expected': j['expected'],
      'textbookPage': j['textbook_page'],
      'reasons': j['reasons'],
      'rating': j['rating'],
      'sceneId': j['scene_id'],
      'recentOps': ops,
      'text': j['text'],
      'appVersion': j['app_version'],
    };
    m.removeWhere((_, v) => v == null);
    return m;
  }

  @override
  Future<FeedbackResult> submit(FeedbackSubmission s) async {
    final token = sessionToken();
    if (token == null || token.isEmpty) return FeedbackResult.failed;
    final base = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    try {
      final r = await httpPost(
        baseUrl.replace(path: '$base/api/identity/feedback'),
        {
          ...extraHeaders,
          'Content-Type': 'application/json',
          'X-Lelexue-Session-Token': token,
        },
        jsonEncode(toWire(s)),
      );
      if (r.status == 200 || r.status == 201) return FeedbackResult.ok;
      if (r.status == 429) return FeedbackResult.rateLimited;
      if (r.status == 400) {
        if (r.body.contains('pii_suspected')) return FeedbackResult.piiSuspected;
        if (r.body.contains('evidence_missing')) {
          return FeedbackResult.evidenceMissing;
        }
      }
      return FeedbackResult.failed;
    } on Object {
      return FeedbackResult.failed;
    }
  }
}
