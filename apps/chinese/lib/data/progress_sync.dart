import 'dart:convert';

import 'package:http/http.dart' as http;

import 'asset_paths.dart';
import 'mastery_sender.dart';

/// 进度上传路径（hub-contract.md 9.3，S-49-a）。
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 语文单元码（CH-69-d）：`chinese:<版本>:<册>:u<N>`，如 `chinese:tongbian:g3a:u2`。
///
/// 不超过 32 个字符；版本与册过长时改用二者的稳定哈希 `chinese:h<8位十六进制>:u<N>`，不截断。
String chineseProgressUnitCode(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) {
  final full = 'chinese:$edition:$volume:u$unit';
  if (full.length <= 32) return full;
  var h = 0x811c9dc5; // FNV-1a 32 位
  for (final c in '$edition:$volume'.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return 'chinese:h${h.toRadixString(16).padLeft(8, '0')}:u$unit';
}

/// 旧单元码 `chinese:u<N>`（CH-65～CH-69-c 上传的数据），只属于缺省册。
String legacyChineseProgressUnitCode(int unit) => 'chinese:u$unit';

/// 进度上传（CH-65）。本地存储始终为准，服务端只是备份。
///
/// - 无令牌（[sessionToken] 为 null 或返回 null）、地址未配置：不发请求。
/// - 非 2xx、网络异常：保留待同步，下次 [sync] / [flush] 再试。
/// - 401：令牌失效，令牌值变化前不再重试；400、403：契约错误，不重试。
class ChineseProgressSync {
  ChineseProgressSync({
    required this.userId,
    required this.sessionToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    http.Client? client,
    this.edition = defaultChineseEdition,
    this.volume = defaultChineseVolume,
  }) : _base = parseDataPlatformBaseUrl(baseUrl)
           ?.toString()
           .replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String userId;
  final String edition;
  final String volume;
  final String? Function()? sessionToken;
  final String? _base;
  final http.Client _client;

  /// 待同步：单元 → 已完成步骤（最新快照）。
  final Map<int, Set<String>> _pending = {};
  String? _rejectedToken;
  bool _flushing = false;

  bool get enabled => _base != null && sessionToken != null;

  /// 待同步的单元数（测试用）。
  int get pendingCount => _pending.length;

  /// 记录某单元最新进度并尝试上传。
  Future<void> sync(int unit, Set<String> steps) {
    if (!enabled) return Future.value();
    _pending[unit] = {...steps};
    return flush();
  }

  Future<void> flush() async {
    if (!enabled || _flushing) return;
    final token = sessionToken!();
    if (token == null || token.isEmpty) return;
    if (_rejectedToken == token) return;
    _flushing = true;
    try {
      for (final unit in _pending.keys.toList()) {
        final steps = _pending[unit]!;
        final body = jsonEncode({
          'userId': userId,
          'unit': chineseProgressUnitCode(
            unit,
            edition: edition,
            volume: volume,
          ),
          'progress': {'version': 1, 'completedSteps': steps.toList()..sort()},
        });
        try {
          final res = await _client
              .post(
                Uri.parse('$_base$progressSyncPath'),
                headers: {
                  'content-type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: body,
              )
              .timeout(const Duration(seconds: 10));
          if (res.statusCode >= 200 && res.statusCode < 300) {
            if (identical(_pending[unit], steps)) _pending.remove(unit);
          } else if (res.statusCode == 401) {
            _rejectedToken = token;
            return;
          } else if (res.statusCode == 400 || res.statusCode == 403) {
            _pending.remove(unit);
          }
        } catch (_) {
          return; // 网络问题：保留待同步
        }
      }
    } finally {
      _flushing = false;
    }
  }
}
