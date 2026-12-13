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

/// 远端抓取函数：返回后台下发的原始 JSON 文本；失败时抛出异常。
typedef PlaytimeConfigFetcher = Future<String?> Function(UserId userId);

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
      if (raw != null) {
        final cfg = parsePlaytimeConfig(jsonDecode(raw));
        if (cfg != null) {
          await _store.write(_key(userId), raw);
          return cfg;
        }
      }
    } on Object {
      // 网络或解析失败：回退缓存。
    }
    final cached = await _store.read(_key(userId));
    if (cached == null) return null;
    try {
      return parsePlaytimeConfig(jsonDecode(cached));
    } on FormatException {
      return null;
    }
  }
}

/// 平台侧最小 HTTP GET 传输：返回状态码与响应体。鉴权头（服务密钥或会话）由传输层自行附加，
/// 本库不持有任何密钥。网络失败请抛出异常。
typedef PlaytimeHttpGet = Future<({int status, String body})> Function(Uri url);

/// 构造调用身份服务 `GET /api/identity/accounts/{userId}/playtime-config` 的抓取函数（S-46-b）。
/// - 200：返回响应体 JSON 文本；
/// - 204：该用户无 playtime_limit（成年人）或后台尚未配置，返回 null；
/// - 其他状态码：抛出 [StateError]，由 [CachedPlaytimeConfigSource] 回退缓存。
PlaytimeConfigFetcher httpPlaytimeConfigFetcher(
  Uri identityBaseUrl,
  PlaytimeHttpGet get,
) {
  return (UserId userId) async {
    final base = identityBaseUrl.path.endsWith('/')
        ? identityBaseUrl.path.substring(0, identityBaseUrl.path.length - 1)
        : identityBaseUrl.path;
    final url = identityBaseUrl.replace(
      path:
          '$base/api/identity/accounts/${Uri.encodeComponent(userId.value)}/playtime-config',
    );
    final res = await get(url);
    if (res.status == 200) return res.body;
    if (res.status == 204) return null;
    throw StateError('playtime config fetch failed: ${res.status}');
  };
}

/// 一步构造：身份服务地址 + 传输 + 本机存储 → 带缓存回退的来源。英语只需注入 [PlaytimeConfigSource]。
PlaytimeConfigSource remotePlaytimeConfigSource({
  required Uri identityBaseUrl,
  required PlaytimeHttpGet get,
  required PlaytimeStore store,
}) => CachedPlaytimeConfigSource(
  httpPlaytimeConfigFetcher(identityBaseUrl, get),
  store,
);
