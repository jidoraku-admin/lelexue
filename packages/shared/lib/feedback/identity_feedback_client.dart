/// 生产用 FeedbackClient：走 Identity 的 POST /api/identity/feedback（S-72-a，docs/architecture/shared/feedback.md 第 2 节）。
/// 不绑定网络库：由平台侧注入 [FeedbackHttpPost]；会话令牌由 [sessionToken] 提供，身份由服务端按会话判定。
library identity_feedback_client;

import 'dart:async';
import 'dart:convert';

import 'feedback_models.dart';

typedef FeedbackHttpPost = Future<({int status, String body})> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

/// 没发出去的反馈存在本机，等网络恢复再发。按账号分开存，换人登录不会发到别人名下。
abstract class FeedbackOutbox {
  Future<List<String>> read(String owner);
  Future<void> write(String owner, List<String> items);
}

class MemoryFeedbackOutbox implements FeedbackOutbox {
  final Map<String, List<String>> data = {};
  @override
  Future<List<String>> read(String owner) async => List.of(data[owner] ?? const []);
  @override
  Future<void> write(String owner, List<String> items) async => data[owner] = List.of(items);
}

class IdentityFeedbackClient implements FeedbackClient {
  IdentityFeedbackClient({
    required this.baseUrl,
    required this.httpPost,
    required this.sessionToken,
    this.extraHeaders = const {},
    this.outbox,
    this.owner,
  });

  /// 失败时存本机并自动重发；[owner] 返回当前账号（没登录为 null，则不存也不发）。
  final FeedbackOutbox? outbox;
  final String? Function()? owner;
  static const outboxLimit = 50;
  bool _flushing = false;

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

  Future<({int status, String body})> _post(String token, String body) {
    final base = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    return httpPost(
      baseUrl.replace(path: '$base/api/identity/feedback'),
      {
        ...extraHeaders,
        'Content-Type': 'application/json',
        'X-Lelexue-Session-Token': token,
      },
      body,
    );
  }

  /// 状态码是否值得以后重发：网络错、没登录、5xx、401/408 会好；400/403/429 重发也不会成。
  static bool _retryable(int status) =>
      status == 401 || status == 408 || status >= 500;

  @override
  Future<FeedbackResult> submit(FeedbackSubmission s) async {
    final body = jsonEncode(toWire(s));
    final token = sessionToken();
    var retry = true;
    if (token != null && token.isNotEmpty) {
      try {
        final r = await _post(token, body);
        if (r.status == 200 || r.status == 201) {
          unawaited(flush());
          return FeedbackResult.ok;
        }
        if (r.status == 429) return FeedbackResult.rateLimited;
        if (r.status == 400) {
          if (r.body.contains('pii_suspected')) return FeedbackResult.piiSuspected;
          if (r.body.contains('evidence_missing')) {
            return FeedbackResult.evidenceMissing;
          }
        }
        retry = _retryable(r.status);
      } on Object {
        retry = true;
      }
    }
    if (!retry) return FeedbackResult.failed;
    final o = outbox;
    final who = owner?.call();
    if (o == null || who == null || who.isEmpty) return FeedbackResult.failed;
    try {
      final items = await o.read(who);
      items.add(body);
      while (items.length > outboxLimit) {
        items.removeAt(0);
      }
      await o.write(who, items);
      return FeedbackResult.queued;
    } on Object {
      return FeedbackResult.failed;
    }
  }

  /// 把本机存着的反馈重发一遍（当前账号的）。成功或服务端明确拒收的就移除，其余留着下次再试。
  Future<void> flush() async {
    final o = outbox;
    final who = owner?.call();
    final token = sessionToken();
    if (o == null || who == null || who.isEmpty || token == null || token.isEmpty) return;
    if (_flushing) return;
    _flushing = true;
    try {
      final items = await o.read(who);
      if (items.isEmpty) return;
      final keep = <String>[];
      var stop = false;
      for (final b in items) {
        if (stop) {
          keep.add(b);
          continue;
        }
        try {
          final r = await _post(token, b);
          if (r.status == 200 || r.status == 201) continue;
          if (_retryable(r.status) || r.status == 429) {
            keep.add(b);
            stop = true;
          }
          // 其余（400/403 等）重发也不会成功，丢弃。
        } on Object {
          keep.add(b);
          stop = true;
        }
      }
      // 期间新入队的不能丢：重读后只去掉已处理的。
      final now = await o.read(who);
      final added = now.length > items.length ? now.sublist(items.length) : const <String>[];
      await o.write(who, [...keep, ...added]);
    } finally {
      _flushing = false;
    }
  }
}
