/// 积分兑换接口定义（S-33-a）。
///
/// 依据 决定 0030 第 12 条、0048（本期免费，开关由管理员后台设置）、0049、0004（不兑现金与实物）。
/// - 只能兑换学习时长或会员时长（[ExchangeTarget]），不得为现金或实物。
/// - 单位（每单位消耗积分、每单位天数）与上限由管理员后台配置：本文件没有任何默认数值，
///   调用方必须传入 [ExchangeRule]。
/// - 兑换开关由后台设置，默认关闭（[ExchangeConfig.enabled]）；开启前须真人与法务确认。
/// - 按 [ExchangeRequest.exchangeId] 幂等；实现见 S-33-b。
library points_exchange;

import '../core/core.dart';

/// 可兑换的目标。不含现金与实物。
enum ExchangeTarget {
  /// 学习时长（天）。
  studyDays,

  /// 会员时长（天）。
  memberDays,
}

/// 后台下发的单条兑换规则。数值无默认。
class ExchangeRule {
  ExchangeRule({
    required this.target,
    required this.pointsPerUnit,
    required this.daysPerUnit,
    this.maxUnitsPerRequest,
    this.maxUnitsPerUser,
  }) {
    if (pointsPerUnit <= 0) {
      throw ArgumentError.value(pointsPerUnit, 'pointsPerUnit', 'must be > 0');
    }
    if (daysPerUnit <= 0) {
      throw ArgumentError.value(daysPerUnit, 'daysPerUnit', 'must be > 0');
    }
    final perReq = maxUnitsPerRequest;
    if (perReq != null && perReq <= 0) {
      throw ArgumentError.value(perReq, 'maxUnitsPerRequest', 'must be > 0');
    }
    final perUser = maxUnitsPerUser;
    if (perUser != null && perUser <= 0) {
      throw ArgumentError.value(perUser, 'maxUnitsPerUser', 'must be > 0');
    }
  }

  final ExchangeTarget target;

  /// 每个兑换单位消耗的积分。
  final int pointsPerUnit;

  /// 每个兑换单位获得的天数。
  final int daysPerUnit;

  /// 单次请求最多兑换单位数；null 表示后台未设。
  final int? maxUnitsPerRequest;

  /// 单个用户累计最多兑换单位数；null 表示后台未设。
  final int? maxUnitsPerUser;
}

/// 后台配置：开关加规则。
class ExchangeConfig {
  const ExchangeConfig({this.enabled = false, this.rules = const []});

  /// 兑换总开关，默认关闭（0048、0030 第 12 条）。
  final bool enabled;
  final List<ExchangeRule> rules;
}

/// 兑换请求。
class ExchangeRequest {
  ExchangeRequest({
    required this.exchangeId,
    required this.userId,
    required this.target,
    required this.units,
  }) {
    if (exchangeId.isEmpty) {
      throw ArgumentError.value(exchangeId, 'exchangeId', 'must not be empty');
    }
    if (units <= 0) {
      throw ArgumentError.value(units, 'units', 'must be > 0');
    }
  }

  /// 请求唯一键，同一键只扣减、发放一次。
  final String exchangeId;
  final UserId userId;
  final ExchangeTarget target;
  final int units;
}

/// 兑换拒绝原因。
enum ExchangeDenied {
  /// 后台开关关闭。
  disabled,

  /// 没有该目标的规则。
  noRule,

  /// 积分不足。
  insufficientPoints,

  /// 超过单次上限。
  overRequestLimit,

  /// 超过个人累计上限。
  overUserLimit,
}

/// 兑换结果：成功（[points]、[days]）或拒绝（[denied]）。
class ExchangeResult {
  const ExchangeResult.granted({required this.points, required this.days})
      : denied = null;
  const ExchangeResult.denied(ExchangeDenied this.denied)
      : points = 0,
        days = 0;

  /// 扣减的积分。
  final int points;

  /// 发放的天数。
  final int days;
  final ExchangeDenied? denied;
  bool get isGranted => denied == null;
}

/// 按配置判定兑换。纯函数，不产生副作用。
///
/// [balance] 为用户当前积分；[alreadyExchangedUnits] 为该用户该目标累计已兑换单位数。
ExchangeResult evaluateExchange(
  ExchangeRequest request,
  ExchangeConfig config, {
  required int balance,
  required int alreadyExchangedUnits,
}) {
  if (balance < 0) {
    throw ArgumentError.value(balance, 'balance', 'must be >= 0');
  }
  if (alreadyExchangedUnits < 0) {
    throw ArgumentError.value(
        alreadyExchangedUnits, 'alreadyExchangedUnits', 'must be >= 0');
  }
  if (!config.enabled) {
    return const ExchangeResult.denied(ExchangeDenied.disabled);
  }
  ExchangeRule? rule;
  for (final r in config.rules) {
    if (r.target == request.target) {
      rule = r;
      break;
    }
  }
  if (rule == null) return const ExchangeResult.denied(ExchangeDenied.noRule);
  final perReq = rule.maxUnitsPerRequest;
  if (perReq != null && request.units > perReq) {
    return const ExchangeResult.denied(ExchangeDenied.overRequestLimit);
  }
  final perUser = rule.maxUnitsPerUser;
  if (perUser != null && alreadyExchangedUnits + request.units > perUser) {
    return const ExchangeResult.denied(ExchangeDenied.overUserLimit);
  }
  final cost = rule.pointsPerUnit * request.units;
  if (balance < cost) {
    return const ExchangeResult.denied(ExchangeDenied.insufficientPoints);
  }
  return ExchangeResult.granted(
      points: cost, days: rule.daysPerUnit * request.units);
}

/// 积分兑换服务接口（实现见 S-33-b）。
abstract class PointsExchangeService {
  /// 处理兑换。同一 [ExchangeRequest.exchangeId] 重复调用返回首次结果，不重复扣减与发放。
  Future<ExchangeResult> exchange(
      ExchangeRequest request, ExchangeConfig config);
}
