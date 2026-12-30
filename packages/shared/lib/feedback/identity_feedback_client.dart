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

  /// 服务端只收 [A-Za-z0-9_.:-]（标识 ≤64、单元/课 ≤32）。把不合规字符换成 _、截断；
  /// 全是汉字等无法保留的标识，用其内容的稳定哈希代替，避免整条反馈被 400 拒收。
  static String? wireToken(Object? v, {int max = 64, bool allowSpace = false}) {
    if (v == null) return null;
    final raw = v.toString();
    final ok = allowSpace ? RegExp(r'^[A-Za-z0-9_.:\- ]+$') : RegExp(r'^[A-Za-z0-9_.:\-]+$');
    if (raw.isNotEmpty && raw.length <= max && ok.hasMatch(raw)) return raw;
    final bad = allowSpace ? RegExp(r'[^A-Za-z0-9_.:\- ]') : RegExp(r'[^A-Za-z0-9_.:\-]');
    var t = raw.replaceAll(bad, '_');
    if (!RegExp(r'[A-Za-z0-9]').hasMatch(t)) {
      var h = 0x811c9dc5;
      for (final c in raw.codeUnits) {
        h = ((h ^ c) * 0x01000193) & 0xffffffff;
      }
      t = 'x${h.toRadixString(16)}';
    } else {
      t = t.replaceAll(RegExp(r'_+'), '_');
    }
    return t.length > max ? t.substring(0, max) : t;
  }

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
      'unit': wireToken(j['unit'], max: 32, allowSpace: true),
      'lesson': wireToken(j['lesson'], max: 32, allowSpace: true),
      'targetId': wireToken(j['target_id']),
      'positionSec': j['position_sec'],
      'kind': j['kind'],
      'wrongTarget': j['wrong_target'],
      'wrongKind': j['wrong_kind'],
      'expected': j['expected'],
      'textbookPage': j['textbook_page'],
      'reasons': j['reasons'],
      'rating': j['rating'],
      'sceneId': wireToken(j['scene_id']),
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
