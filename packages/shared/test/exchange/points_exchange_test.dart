// S-33-a：积分兑换规则校验与纯判定函数测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exchange/points_exchange.dart';

void main() {
  ExchangeRequest req(int units,
          {ExchangeTarget t = ExchangeTarget.studyDays}) =>
      ExchangeRequest(
          exchangeId: 'x1', userId: UserId('u1'), target: t, units: units);
  final rule = ExchangeRule(
      target: ExchangeTarget.studyDays,
      pointsPerUnit: 10,
      daysPerUnit: 2,
      maxUnitsPerRequest: 3,
      maxUnitsPerUser: 5);
  final on = ExchangeConfig(enabled: true, rules: [rule]);

  test('默认关闭', () {
    final r = evaluateExchange(req(1), const ExchangeConfig(),
        balance: 100, alreadyExchangedUnits: 0);
    expect(r.denied, ExchangeDenied.disabled);
  });
  test('无规则', () {
    final r = evaluateExchange(req(1, t: ExchangeTarget.memberDays), on,
        balance: 100, alreadyExchangedUnits: 0);
    expect(r.denied, ExchangeDenied.noRule);
  });
  test('成功计算积分与天数', () {
    final r =
        evaluateExchange(req(3), on, balance: 30, alreadyExchangedUnits: 0);
    expect(r.isGranted, isTrue);
    expect(r.points, 30);
    expect(r.days, 6);
  });
  test('积分不足', () {
    expect(
        evaluateExchange(req(2), on, balance: 19, alreadyExchangedUnits: 0)
            .denied,
        ExchangeDenied.insufficientPoints);
  });
  test('单次与个人上限', () {
    expect(
        evaluateExchange(req(4), on, balance: 99, alreadyExchangedUnits: 0)
            .denied,
        ExchangeDenied.overRequestLimit);
    expect(
        evaluateExchange(req(3), on, balance: 99, alreadyExchangedUnits: 3)
            .denied,
        ExchangeDenied.overUserLimit);
    expect(
        evaluateExchange(req(2), on, balance: 99, alreadyExchangedUnits: 3)
            .isGranted,
        isTrue);
  });
  test('非法参数', () {
    expect(() => req(0), throwsArgumentError);
    expect(
        () => ExchangeRule(
            target: ExchangeTarget.studyDays, pointsPerUnit: 0, daysPerUnit: 1),
        throwsArgumentError);
    expect(
        () => evaluateExchange(req(1), on,
            balance: -1, alreadyExchangedUnits: 0),
        throwsArgumentError);
  });
}
