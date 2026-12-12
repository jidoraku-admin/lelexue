/// 未成年人模式（WBS 17.7，英语-112，#907）：领域逻辑。
///
/// 依据：0006 A1、0030 第 10 条、identity.md §10。
/// - 16 周岁以下启用；判定只在服务端完成（getMinorState），客户端不自行判断年龄；
/// - 限制项：no_social、no_purchase、push_night_quiet、playtime_limit；
/// - 读取失败或响应畸形时按未成年人处理（宁多判，不少判）。
/// 界面接入与法务范围确认待后续。
library;

/// 限制项（identity.md §10.3）。
enum MinorRestriction {
  noSocial('no_social'),
  noPurchase('no_purchase'),
  pushNightQuiet('push_night_quiet'),
  playtimeLimit('playtime_limit');

  const MinorRestriction(this.code);
  final String code;
}

/// 英语侧需要受限制的功能入口。
enum GatedFeature { social, purchase, pushNotification, playtimeReminder }

/// 服务端返回的状态，对应 MinorState。
class MinorState {
  const MinorState({
    required this.minor,
    this.source = 'default',
    this.restrictionCodes = const [],
  });

  /// 无法确认时使用：按未成年人，全部限制项生效。
  factory MinorState.assumeMinor() => MinorState(
        minor: true,
        source: 'default',
        restrictionCodes: [for (final r in MinorRestriction.values) r.code],
      );

  /// 解析服务端 JSON；缺字段或类型不对时按未成年人处理。
  factory MinorState.fromJson(Object? json) {
    if (json is! Map || json['minor'] is! bool) return MinorState.assumeMinor();
    final minor = json['minor'] as bool;
    final raw = json['restrictions'];
    final codes = raw is List ? raw.whereType<String>().toList() : <String>[];
    return MinorState(
      minor: minor,
      source: json['source'] is String ? json['source'] as String : 'default',
      restrictionCodes: minor ? codes : const [],
    );
  }

  final bool minor;
  final String source;
  final List<String> restrictionCodes;

  bool has(MinorRestriction r) => restrictionCodes.contains(r.code);
}

/// 传输层：GET /accounts/{userId}/minor-state。返回解析后的 JSON，失败抛异常。
typedef MinorStateTransport = Future<Object?> Function(String userId);

/// 读取状态；任何失败都按未成年人处理。
Future<MinorState> loadMinorState(
  MinorStateTransport transport,
  String userId,
) async {
  try {
    return MinorState.fromJson(await transport(userId));
  } catch (_) {
    return MinorState.assumeMinor();
  }
}

/// 按状态决定功能是否可用。
class MinorModePolicy {
  const MinorModePolicy(this.state);
  final MinorState state;

  bool get active => state.minor;

  /// 服务端下发了对应限制项时，该功能关闭。
  /// 英语 MVP 本身没有社交与消费入口，这里是兜底开关。
  bool isAllowed(GatedFeature f) => switch (f) {
        GatedFeature.social => !state.has(MinorRestriction.noSocial),
        GatedFeature.purchase => !state.has(MinorRestriction.noPurchase),
        GatedFeature.pushNotification => true,
        GatedFeature.playtimeReminder => true,
      };

  /// 夜间静默是否强制（22:00–8:00 不推送，17.3）。
  bool get nightQuietEnforced => state.has(MinorRestriction.pushNightQuiet);

  /// 是否启用每日时长提醒（17.8）。
  bool get playtimeLimitEnforced => state.has(MinorRestriction.playtimeLimit);
}
