/// 跟读评分的监护人授权记录与服务装配（S-70-a）。
///
/// 授权只能由监护人开启，学生端不能自行开启；任何一方都可以关闭
/// （英语 17.3、决定 0091）。授权记录只含是否同意与 UTC 时间，不含音频。
/// 上线前须法务复核授权文案与保存方式（0017、0048）。
library read_along_consent;

import '../core/core.dart';
import 'read_along.dart';
import 'read_along_channel.dart';

/// 授权操作者。
enum ReadAlongActor { guardian, student }

class ReadAlongConsentException implements Exception {
  ReadAlongConsentException(this.message);
  final String message;
  @override
  String toString() => 'ReadAlongConsentException: $message';
}

/// 内存实现：按用户记录授权；默认未授权。
class InMemoryReadAlongConsent {
  final Map<UserId, DateTime> _grantedAt = {};

  /// 开启授权：只有监护人可以。重复开启保留最早时间。
  void grant(UserId userId, {required ReadAlongActor actor, DateTime? at}) {
    if (actor != ReadAlongActor.guardian) {
      throw ReadAlongConsentException('only guardian can enable read-along');
    }
    _grantedAt[userId] ??= (at ?? DateTime.now()).toUtc();
  }

  /// 关闭授权：监护人或学生都可以；关闭后再开启须监护人重新授权。
  void revoke(UserId userId) => _grantedAt.remove(userId);

  DateTime? grantedAt(UserId userId) => _grantedAt[userId];

  /// 供 [ReadAlongService] 使用的授权来源，绑定到当前用户。
  ReadAlongConsentSource sourceFor(UserId userId) => _BoundSource(this, userId);
}

class _BoundSource implements ReadAlongConsentSource {
  _BoundSource(this._store, this._userId);
  final InMemoryReadAlongConsent _store;
  final UserId _userId;

  @override
  Future<bool> hasGuardianConsent() async => _store.grantedAt(_userId) != null;
}

/// 装配服务：探测本平台的本机识别通道，没有（含 Web）则服务回「不支持」，
/// 调用方保留听读对比。绝不接入云端识别。
Future<ReadAlongService> createReadAlongService({
  required ReadAlongConsentSource consent,
  ReadAlongEngine? localEngine,
}) async {
  // localEngine：Web 本机模型等「在设备上运行」的引擎；runsOnDevice 为 false 时
  // 服务按无引擎处理。原生通道优先，其次 localEngine。
  final engine = await ReadAlongChannelEngine.create() ?? localEngine;
  return ReadAlongService(engine: engine, consent: consent);
}
