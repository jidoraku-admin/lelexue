import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/subject_code.dart';
import 'package:shared/progress/progress_pull.dart';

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
    this.renewToken,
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

  /// 401 后取别的标签页换发的新令牌（S-81-k，hub 注入 AuthController.renewToken）。
  /// 返回与失败令牌不同的非空令牌才重发，每次请求最多一次（CH-210）。
  final Future<String?> Function(String? failed)? renewToken;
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

  /// 进度取回（CH-67，S-53-a）：返回服务端各单元已完成步骤（只含 [units] 中的单元）。
  ///
  /// 无令牌、地址未配置、断网、401 等一律返回空表，不抛出；兼容旧码 `chinese:u<N>`（仅缺省册）。
  /// 同一单元新旧码并存时步骤取并集。
  Future<Map<int, Set<String>>> pull(Iterable<int> units) async {
    final base = _base;
    if (base == null || sessionToken == null) return const {};
    final client = ProgressPullClient(
      subject: SubjectCode.chinese,
      baseUrl: Uri.parse(base),
      tokenOf: sessionToken!,
      renewToken: renewToken,
      httpGet: (uri, headers) async {
        final r = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 10));
        return (status: r.statusCode, body: r.body);
      },
    );
    final res = await client.pull();
    if (res.status != ProgressPullStatus.ok) return const {};
    final isDefault =
        edition == defaultChineseEdition && volume == defaultChineseVolume;
    final byCode = <String, int>{};
    for (final u in units) {
      byCode[chineseProgressUnitCode(
            u,
            edition: edition,
            volume: volume,
          ).substring('chinese:'.length)] =
          u;
      if (isDefault) {
        byCode[legacyChineseProgressUnitCode(u).substring('chinese:'.length)] =
            u;
      }
    }
    final out = <int, Set<String>>{};
    for (final s in res.snapshots) {
      final unit = byCode[s.unit];
      final steps = s.progress['completedSteps'];
      if (unit == null || steps is! List) continue;
      (out[unit] ??= {}).addAll(steps.whereType<String>());
    }
    return out;
  }

  Future<void> flush() async {
    if (!enabled || _flushing) return;
    final current = sessionToken!();
    if (current == null || current.isEmpty) return;
    var token = current;
    if (_rejectedToken == current) return;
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
          Future<http.Response> send(String t) => _client
              .post(
                Uri.parse('$_base$progressSyncPath'),
                headers: {
                  'content-type': 'application/json',
                  'Authorization': 'Bearer $t',
                },
                body: body,
              )
              .timeout(const Duration(seconds: 10));
          var res = await send(token);
          if (res.statusCode == 401 && renewToken != null) {
            final fresh = await renewToken!(token);
            if (fresh != null && fresh.isNotEmpty && fresh != token) {
              token = fresh;
              res = await send(fresh);
            }
          }
          if (res.statusCode >= 200 && res.statusCode < 300) {
            if (identical(_pending[unit], steps)) _pending.remove(unit);
          } else if (res.statusCode == 401) {
            _rejectedToken = current;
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
