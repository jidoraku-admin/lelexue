/// 防沉迷时长配置下发接口（S-46-b）。
///
/// 依据 决定 0030 第 7 条：每日上限与提醒提前量由后台配置，具体数值不写入本仓库。
/// 本文件没有任何默认数值：
/// - [parsePlaytimeConfig] 把后台下发的 JSON 解析为 [PlaytimeConfig]，字段缺失或非法返回 null；
/// - [PlaytimeConfigSource] 是下发来源抽象，平台侧实现网络请求；
/// - [CachedPlaytimeConfigSource] 在来源之上做本机缓存，来源失败时回退到上次成功下发的配置，
///   从未取得过配置时返回 null（调用方按 [PlaytimeTracker.reminder] 约定不提醒，不自行假设数值）。
/// 英语每日时长行通过 [PlaytimeConfigSource.load] 读取。
library playtime_config_source;

import 'dart:convert';

import '../core/core.dart';
import 'local_playtime_tracker.dart';
import 'playtime.dart';

/// 解析后台下发的配置 JSON：`{"dailyLimitMinutes": int, "reminderLeadMinutes": int}`。
/// 缺字段、类型不符或数值不满足 [PlaytimeConfig] 约束时返回 null。
PlaytimeConfig? parsePlaytimeConfig(Object? json) {
  if (json is! Map) return null;
  final limit = json['dailyLimitMinutes'];
  final lead = json['reminderLeadMinutes'];
  if (limit is! int || lead is! int) return null;
  try {
    return PlaytimeConfig(dailyLimitMinutes: limit, reminderLeadMinutes: lead);
  } on ArgumentError {
    return null;
  }
}

/// 配置来源。返回 null 表示该用户无 playtime_limit 或暂未取得配置。
abstract class PlaytimeConfigSource {
  Future<PlaytimeConfig?> load(UserId userId);
}

/// 远端抓取函数：返回后台下发的原始 JSON 文本；失败（网络、5xx 等）时抛出异常。
/// 返回 null 表示服务端明确答复「不适用或未配置」（身份服务 404），此时清除本机缓存、不提醒。
typedef PlaytimeConfigFetcher = Future<String?> Function(UserId userId);

/// 最小 HTTP GET 抽象，返回状态码与响应体。由平台侧用 dart:io / package:http 等实现并注入，
/// 共通包不绑定具体网络库，也不保存服务密钥。
typedef PlaytimeHttpGet = Future<({int status, String body})> Function(
  Uri uri,
  Map<String, String> headers,
);

/// 身份服务下发接口的抓取实现（S-46-b）：`GET {baseUrl}/api/identity/accounts/{userId}/playtime-config`。
/// - 200：返回响应体；
/// - 404：返回 null（不是带 playtime_limit 的未成年人，或后台尚未配置）；
/// - 其他状态：抛出异常，由 [CachedPlaytimeConfigSource] 回退缓存。
/// [headers] 由调用方提供（如网关注入的鉴权头）。英语每日时长行只需注入 [httpGet] 与 [baseUrl]。
PlaytimeConfigFetcher identityPlaytimeConfigFetcher({
  required Uri baseUrl,
  required PlaytimeHttpGet httpGet,
  Map<String, String> headers = const {},
}) {
  return (UserId userId) async {
    final base = baseUrl.path.endsWith('/')
        ? baseUrl.path.substring(0, baseUrl.path.length - 1)
        : baseUrl.path;
    final uri = baseUrl.replace(
      path:
          '$base/api/identity/accounts/'
          '${Uri.encodeComponent(userId.value)}/playtime-config',
    );
    final r = await httpGet(uri, headers);
    if (r.status == 200) return r.body;
    if (r.status == 404) return null;
    throw StateError('playtime config fetch failed: ${r.status}');
  };
}

/// 远端抓取并本机缓存。缓存只存配置本身（不含学习数据），按 [UserId] 隔离。
class CachedPlaytimeConfigSource implements PlaytimeConfigSource {
  CachedPlaytimeConfigSource(this._fetch, this._store);

  final PlaytimeConfigFetcher _fetch;
  final PlaytimeStore _store;

  static String _key(UserId u) => 'playtime.config.v1.${u.value}';

  @override
  Future<PlaytimeConfig?> load(UserId userId) async {
    try {
      final raw = await _fetch(userId);
      if (raw == null) {
        // 服务端明确答复无配置：清除旧缓存（写入空串，读取时解析为 null）。
        await _store.write(_key(userId), '');
        return null;
      }
      final cfg = parsePlaytimeConfig(jsonDecode(raw));
      if (cfg != null) {
        await _store.write(_key(userId), raw);
        return cfg;
      }
    } on Object {
      // 网络或解析失败：回退缓存。
    }
    final cached = await _store.read(_key(userId));
    if (cached == null || cached.isEmpty) return null;
    try {
      return parsePlaytimeConfig(jsonDecode(cached));
    } on FormatException {
      return null;
    }
  }
}
