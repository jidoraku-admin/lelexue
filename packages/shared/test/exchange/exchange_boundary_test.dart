// S-33-d：兑换边界与并发测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exchange/exchange_entry.dart';
import 'package:shared/exchange/points_exchange.dart';

class _Acct implements ExchangePointsAccount {
  _Acct(this.bal);
  int bal;
  int debitCalls = 0;
  final Set<String> seen = {};
  @override
  Future<int> balance(UserId u) async {
    await Future<void>.delayed(Duration.zero);
    return bal;
  }

  @override
  Future<void> debit(UserId u, int p, String id) async {
    debitCalls++;
    if (seen.add(id)) bal -= p;
  }
}

class _Sink implements ExchangeDurationSink {
  int days = 0;
  final Set<String> seen = {};
  @override
  Future<void> grantDays(UserId u, ExchangeTarget t, int d, String id) async {
    if (seen.add(id)) days += d;
  }
}

class _FailSink implements ExchangeDurationSink {
  @override
  Future<void> grantDays(UserId u, ExchangeTarget t, int d, String id) async {
    throw StateError('down');
  }
}

ExchangeRule _rule({int? perReq, int? perUser}) => ExchangeRule(
  target: ExchangeTarget.studyDays,
  pointsPerUnit: 10,
  daysPerUnit: 2,
  maxUnitsPerRequest: perReq,
  maxUnitsPerUser: perUser,
);

ExchangeRequest _req(String id, int units, {String user = 'u1'}) =>
    ExchangeRequest(
      exchangeId: id,
      userId: UserId(user),
      target: ExchangeTarget.studyDays,
      units: units,
    );

ExchangeConfig _cfg({int? perReq, int? perUser}) => ExchangeConfig(
  enabled: true,
  rules: [_rule(perReq: perReq, perUser: perUser)],
);

ExchangeResult _eval(
  int id,
  int units,
  ExchangeConfig c, {
  required int balance,
  int done = 0,
}) => evaluateExchange(
  _req('e$id', units),
  c,
  balance: balance,
  alreadyExchangedUnits: done,
);

void main() {
  late _Acct acct;
  late _Sink sink;
  late PointsExchangeServiceImpl svc;
  void setUpSvc(int bal) {
    acct = _Acct(bal);
    sink = _Sink();
    svc = PointsExchangeServiceImpl(
      ledger: InMemoryExchangeLedger(),
      account: acct,
      sink: sink,
    );
  }

  group('边界', () {
    test('余额恰好等于花费可兑换，差 1 不行', () {
      expect(_eval(1, 3, _cfg(), balance: 30).isGranted, isTrue);
      expect(
        _eval(1, 3, _cfg(), balance: 29).denied,
        ExchangeDenied.insufficientPoints,
      );
    });

    test('单次上限恰好通过，超 1 拒绝', () {
      expect(_eval(1, 5, _cfg(perReq: 5), balance: 999).isGranted, isTrue);
      expect(
        _eval(1, 6, _cfg(perReq: 5), balance: 999).denied,
        ExchangeDenied.overRequestLimit,
      );
    });

    test('个人累计上限恰好用满通过，超 1 拒绝', () {
      expect(
        _eval(1, 2, _cfg(perUser: 5), balance: 999, done: 3).isGranted,
        isTrue,
      );
      expect(
        _eval(1, 3, _cfg(perUser: 5), balance: 999, done: 3).denied,
        ExchangeDenied.overUserLimit,
      );
    });

    test('余额 0 与余额为负', () {
      expect(
        _eval(1, 1, _cfg(), balance: 0).denied,
        ExchangeDenied.insufficientPoints,
      );
      expect(() => _eval(1, 1, _cfg(), balance: -1), throwsArgumentError);
    });

    test('开关关闭优先于其他判定', () {
      final r = _eval(1, 999, ExchangeConfig(rules: [_rule()]), balance: 0);
      expect(r.denied, ExchangeDenied.disabled);
    });

    test('只配了另一目标时为 noRule', () {
      final r = evaluateExchange(
        ExchangeRequest(
          exchangeId: 'a',
          userId: UserId('u1'),
          target: ExchangeTarget.memberDays,
          units: 1,
        ),
        _cfg(),
        balance: 100,
        alreadyExchangedUnits: 0,
      );
      expect(r.denied, ExchangeDenied.noRule);
    });

    test('非法请求：空 id、0 或负单位', () {
      expect(() => _req('', 1), throwsArgumentError);
      expect(() => _req('a', 0), throwsArgumentError);
      expect(() => _req('a', -1), throwsArgumentError);
    });

    test('非法规则：0 或负数', () {
      expect(
        () => ExchangeRule(
          target: ExchangeTarget.studyDays,
          pointsPerUnit: 0,
          daysPerUnit: 1,
        ),
        throwsArgumentError,
      );
      expect(() => _rule(perReq: 0), throwsArgumentError);
      expect(() => _rule(perUser: -1), throwsArgumentError);
    });
  });

  group('并发', () {
    test('同一用户多个不同请求并发，余额只够一次', () async {
      setUpSvc(30);
      final rs = await Future.wait([
        for (var i = 0; i < 5; i++) svc.exchange(_req('r$i', 3), _cfg()),
      ]);
      expect(rs.where((r) => r.isGranted).length, 1);
      expect(
        rs.where((r) => r.denied == ExchangeDenied.insufficientPoints).length,
        4,
      );
      expect(acct.bal, 0);
      expect(sink.days, 6);
    });

    test('并发个人上限不突破', () async {
      setUpSvc(1000);
      final rs = await Future.wait([
        for (var i = 0; i < 6; i++)
          svc.exchange(_req('r$i', 2), _cfg(perUser: 5)),
      ]);
      expect(rs.where((r) => r.isGranted).length, 2);
      expect(acct.bal, 960);
      expect(sink.days, 8);
    });

    test('同键并发 10 次只扣一次', () async {
      setUpSvc(100);
      final rs = await Future.wait([
        for (var i = 0; i < 10; i++) svc.exchange(_req('same', 2), _cfg()),
      ]);
      expect(rs.every((r) => r.isGranted), isTrue);
      expect(acct.debitCalls, 1);
      expect(acct.bal, 80);
    });

    test('不同用户并发互不影响', () async {
      setUpSvc(60);
      final rs = await Future.wait([
        svc.exchange(_req('a', 3, user: 'u1'), _cfg()),
        svc.exchange(_req('b', 3, user: 'u2'), _cfg()),
      ]);
      expect(rs.every((r) => r.isGranted), isTrue);
    });

    test('前一个请求抛异常不阻塞同用户后续请求', () async {
      setUpSvc(100);
      final bad = PointsExchangeServiceImpl(
        ledger: InMemoryExchangeLedger(),
        account: acct,
        sink: _FailSink(),
      );
      final f1 = bad.exchange(_req('x', 1), _cfg());
      final w1 = expectLater(f1, throwsA(isA<StateError>()));
      final f2 = bad.exchange(_req('y', 1), _cfg());
      final w2 = expectLater(f2, throwsA(isA<StateError>()));
      await w1;
      await w2;
      await expectLater(
        bad.exchange(_req('z', 1), _cfg()),
        throwsA(isA<StateError>()),
      );
    });

    test('开关中途关闭：之后的请求被拒，已完成不受影响', () async {
      setUpSvc(100);
      final ok = await svc.exchange(_req('a', 1), _cfg());
      expect(ok.isGranted, isTrue);
      final no = await svc.exchange(_req('b', 1), const ExchangeConfig());
      expect(no.denied, ExchangeDenied.disabled);
      expect(acct.bal, 90);
      final again = await svc.exchange(_req('a', 1), const ExchangeConfig());
      expect(again.isGranted, isTrue);
      expect(acct.bal, 90);
    });

    test('入口控制器：连续提交不同请求使用不同 id', () async {
      setUpSvc(100);
      var n = 0;
      final l = InMemoryExchangeLedger();
      final c = ExchangeEntryController(
        userId: UserId('u1'),
        service: PointsExchangeServiceImpl(
          ledger: l,
          account: acct,
          sink: sink,
        ),
        account: acct,
        ledger: l,
        config: _cfg(),
        idFactory: () => 'id${++n}',
      );
      await c.submit(ExchangeTarget.studyDays, 1);
      await c.submit(ExchangeTarget.studyDays, 1);
      expect(n, 2);
      expect(acct.bal, 80);
    });
  });
}
