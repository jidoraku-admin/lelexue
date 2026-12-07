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
  serviceTests();
}

// S-33-b：兑换实现测试（幂等、扣减、发放、失败重试、并发）。
class _Account implements ExchangePointsAccount {
  _Account(this.bal);
  int bal;
  final Set<String> seen = {};
  int debits = 0;
  @override
  Future<int> balance(UserId u) async => bal;
  @override
  Future<void> debit(UserId u, int p, String id) async {
    if (!seen.add(id)) return;
    debits++;
    bal -= p;
  }
}

class _Sink implements ExchangeDurationSink {
  final Set<String> seen = {};
  int days = 0;
  bool failOnce = false;
  @override
  Future<void> grantDays(UserId u, ExchangeTarget t, int d, String id) async {
    if (failOnce) {
      failOnce = false;
      throw StateError('sink down');
    }
    if (!seen.add(id)) return;
    days += d;
  }
}

void serviceTests() {
  final cfg = ExchangeConfig(enabled: true, rules: [
    ExchangeRule(
        target: ExchangeTarget.studyDays,
        pointsPerUnit: 10,
        daysPerUnit: 2,
        maxUnitsPerUser: 4)
  ]);
  ExchangeRequest rq(String id, int units) => ExchangeRequest(
      exchangeId: id,
      userId: UserId('u1'),
      target: ExchangeTarget.studyDays,
      units: units);

  late _Account acc;
  late _Sink sink;
  late PointsExchangeServiceImpl svc;
  setUp(() {
    acc = _Account(100);
    sink = _Sink();
    svc = PointsExchangeServiceImpl(
        ledger: InMemoryExchangeLedger(), account: acc, sink: sink);
  });

  test('S-33-b 扣减并发放', () async {
    final r = await svc.exchange(rq('a', 2), cfg);
    expect(r.isGranted, isTrue);
    expect(acc.bal, 80);
    expect(sink.days, 4);
  });
  test('S-33-b 重复请求幂等', () async {
    await svc.exchange(rq('a', 2), cfg);
    final r = await svc.exchange(rq('a', 2), cfg);
    expect(r.points, 20);
    expect(acc.debits, 1);
    expect(sink.days, 4);
  });
  test('S-33-b 并发同键合并', () async {
    final rs = await Future.wait([
      svc.exchange(rq('a', 1), cfg),
      svc.exchange(rq('a', 1), cfg),
    ]);
    expect(rs.every((r) => r.isGranted), isTrue);
    expect(acc.debits, 1);
  });
  test('S-33-b 拒绝不扣减，重复返回首次拒绝', () async {
    final off = await svc.exchange(rq('a', 1), const ExchangeConfig());
    expect(off.denied, ExchangeDenied.disabled);
    final again = await svc.exchange(rq('a', 1), cfg);
    expect(again.denied, ExchangeDenied.disabled);
    expect(acc.debits, 0);
    expect(sink.days, 0);
  });
  test('S-33-b 个人上限按累计计算，并发不突破', () async {
    final rs = await Future.wait([
      svc.exchange(rq('a', 3), cfg),
      svc.exchange(rq('b', 3), cfg),
    ]);
    expect(rs[0].isGranted, isTrue);
    expect(rs[1].denied, ExchangeDenied.overUserLimit);
    expect(acc.bal, 70);
  });
  test('S-33-b 发放失败不记账，重试不重复扣减', () async {
    sink.failOnce = true;
    await expectLater(svc.exchange(rq('a', 2), cfg), throwsStateError);
    expect(acc.bal, 80);
    final r = await svc.exchange(rq('a', 2), cfg);
    expect(r.isGranted, isTrue);
    expect(acc.bal, 80);
    expect(sink.days, 4);
    final r2 = await svc.exchange(rq('b', 2), cfg);
    expect(r2.isGranted, isTrue);
    final r3 = await svc.exchange(rq('c', 1), cfg);
    expect(r3.denied, ExchangeDenied.overUserLimit);
  });
  test('S-33-b 积分不足不扣减', () async {
    acc.bal = 5;
    final r = await svc.exchange(rq('a', 1), cfg);
    expect(r.denied, ExchangeDenied.insufficientPoints);
    expect(acc.debits, 0);
  });
}
