// S-33-c：兑换入口控制器测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exchange/exchange_entry.dart';
import 'package:shared/exchange/points_exchange.dart';

class _Acct implements ExchangePointsAccount {
  _Acct(this.bal);
  int bal;
  final Set<String> seen = {};
  @override
  Future<int> balance(UserId u) async => bal;
  @override
  Future<void> debit(UserId u, int p, String id) async {
    if (seen.add(id)) bal -= p;
  }
}

class _Sink implements ExchangeDurationSink {
  int days = 0;
  bool failOnce = false;
  final Set<String> seen = {};
  @override
  Future<void> grantDays(UserId u, ExchangeTarget t, int d, String id) async {
    if (failOnce) {
      failOnce = false;
      throw StateError('network');
    }
    if (seen.add(id)) days += d;
  }
}

void main() {
  final rule = ExchangeRule(
      target: ExchangeTarget.studyDays, pointsPerUnit: 10, daysPerUnit: 2);
  late _Acct acct;
  late _Sink sink;
  late InMemoryExchangeLedger ledger;
  var n = 0;
  ExchangeEntryController make(ExchangeConfig c) {
    acct = _Acct(100);
    sink = _Sink();
    ledger = InMemoryExchangeLedger();
    n = 0;
    return ExchangeEntryController(
      userId: UserId('u1'),
      service:
          PointsExchangeServiceImpl(ledger: ledger, account: acct, sink: sink),
      account: acct,
      ledger: ledger,
      config: c,
      idFactory: () => 'id${++n}',
    );
  }

  test('开关关闭或无规则时不显示', () {
    expect(make(const ExchangeConfig()).visible, isFalse);
    expect(make(const ExchangeConfig(enabled: true)).visible, isFalse);
    expect(make(ExchangeConfig(enabled: true, rules: [rule])).visible, isTrue);
  });

  test('预览不扣积分，与提交一致', () async {
    final c = make(ExchangeConfig(enabled: true, rules: [rule]));
    final p = await c.preview(ExchangeTarget.studyDays, 3);
    expect(p.canExchange, isTrue);
    expect([p.points, p.days], [30, 6]);
    expect(acct.bal, 100);
    final r = await c.submit(ExchangeTarget.studyDays, 3);
    expect([r.points, r.days], [p.points, p.days]);
    expect(acct.bal, 70);
  });

  test('预览显示拒绝原因', () async {
    final c = make(ExchangeConfig(enabled: true, rules: [rule]));
    final p = await c.preview(ExchangeTarget.studyDays, 11);
    expect(p.denied, ExchangeDenied.insufficientPoints);
  });

  test('失败重试复用同一 exchangeId，不重复扣减', () async {
    final c = make(ExchangeConfig(enabled: true, rules: [rule]));
    sink.failOnce = true;
    await expectLater(
        c.submit(ExchangeTarget.studyDays, 1), throwsA(isA<StateError>()));
    final r = await c.submit(ExchangeTarget.studyDays, 1);
    expect(r.isGranted, isTrue);
    expect(n, 1);
    expect(acct.bal, 90);
    expect(sink.days, 2);
    await c.submit(ExchangeTarget.studyDays, 1);
    expect(n, 2);
  });
}
