/// 各科兑换入口控制器（S-33-c）。纯 Dart、无界面，学科入口页直接绑定。
///
/// 依据 决定 0030 第 12 条、0048、0004。
/// - 后台开关关闭时 [ExchangeEntryController.visible] 为 false，学科不显示入口。
/// - 展示用预览 [ExchangeEntryController.preview] 与实际兑换使用同一判定函数。
/// - 提交失败（抛异常）后重试复用同一 exchangeId，保证不重复扣减。
/// - 数值全部来自后台配置，无默认值。
library exchange_entry;

import '../core/core.dart';
import 'points_exchange.dart';

/// 入口预览：给界面显示"将消耗多少积分、得到多少天"或不可兑换原因。
class ExchangePreview {
  const ExchangePreview._(this.result);
  final ExchangeResult result;
  bool get canExchange => result.isGranted;
  int get points => result.points;
  int get days => result.days;
  ExchangeDenied? get denied => result.denied;
}

/// 每个学科入口持有一个控制器。
class ExchangeEntryController {
  ExchangeEntryController({
    required this.userId,
    required this.service,
    required this.account,
    required this.ledger,
    required this.config,
    required this.idFactory,
  });

  final UserId userId;
  final PointsExchangeService service;
  final ExchangePointsAccount account;
  final ExchangeLedger ledger;

  /// 后台下发的配置；刷新时由学科入口重新赋值。
  ExchangeConfig config;

  /// 生成请求唯一键（例如 uuid）。由接入层注入，便于测试。
  final String Function() idFactory;

  String? _pending;

  /// 是否显示入口：开关开启且至少有一条规则。
  bool get visible => config.enabled && config.rules.isNotEmpty;

  /// 可兑换的目标，按规则顺序。
  List<ExchangeTarget> get targets =>
      [for (final r in config.rules) r.target];

  /// 预览兑换 [units] 个单位 [target]；不产生任何副作用。
  Future<ExchangePreview> preview(ExchangeTarget target, int units) async {
    final req = ExchangeRequest(
        exchangeId: 'preview', userId: userId, target: target, units: units);
    return ExchangePreview._(evaluateExchange(
      req,
      config,
      balance: await account.balance(userId),
      alreadyExchangedUnits: await ledger.exchangedUnits(userId, target),
    ));
  }

  /// 提交兑换。上一次提交抛出异常（网络失败）时，再次调用复用同一 exchangeId。
  /// 成功或被拒后清除，下一次为新请求。
  Future<ExchangeResult> submit(ExchangeTarget target, int units) async {
    final id = _pending ??= idFactory();
    final req = ExchangeRequest(
        exchangeId: id, userId: userId, target: target, units: units);
    final result = await service.exchange(req, config);
    _pending = null;
    return result;
  }
}
