import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/read_along/read_along_consent.dart';

class _OnDevice implements ReadAlongEngine {
  @override
  bool get runsOnDevice => true;
  @override
  Future<bool> isOfflineReady() async => true;
  @override
  Future<String> listenOnce({required Duration timeout}) async => 'hello world';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final u = UserId('u1');

  test('默认未授权，学生不能开启', () async {
    final c = InMemoryReadAlongConsent();
    expect(await c.sourceFor(u).hasGuardianConsent(), isFalse);
    expect(() => c.grant(u, actor: ReadAlongActor.student),
        throwsA(isA<ReadAlongConsentException>()));
    expect(await c.sourceFor(u).hasGuardianConsent(), isFalse);
  });

  test('监护人开启后可用，关闭后需重新授权', () async {
    final c = InMemoryReadAlongConsent();
    c.grant(u, actor: ReadAlongActor.guardian, at: DateTime.utc(2026, 12, 24));
    expect(c.grantedAt(u), DateTime.utc(2026, 12, 24));
    final svc = ReadAlongService(engine: _OnDevice(), consent: c.sourceFor(u));
    expect(await svc.availability(), ReadAlongAvailability.available);
    expect((await svc.scoreSentence('Hello world'))!.matchTenths, 10);
    c.revoke(u);
    expect(await svc.availability(), ReadAlongAvailability.notAuthorized);
    expect(await svc.scoreSentence('Hello world'), isNull);
  });

  test('授权按用户隔离；重复开启保留最早时间', () {
    final c = InMemoryReadAlongConsent();
    c.grant(u, actor: ReadAlongActor.guardian, at: DateTime.utc(2026, 12, 1));
    c.grant(u, actor: ReadAlongActor.guardian, at: DateTime.utc(2026, 12, 9));
    expect(c.grantedAt(u), DateTime.utc(2026, 12, 1));
    expect(c.grantedAt(UserId('u2')), isNull);
  });

  test('无原生通道时装配出不支持的服务', () async {
    final c = InMemoryReadAlongConsent()
      ..grant(u, actor: ReadAlongActor.guardian);
    final svc = await createReadAlongService(consent: c.sourceFor(u));
    expect(await svc.availability(), ReadAlongAvailability.unsupported);
  });

  test('Web 无通道时可注册本机引擎；云端引擎被忽略', () async {
    final c = InMemoryReadAlongConsent();
    c.grant(u, actor: ReadAlongActor.guardian);
    final ok = await createReadAlongService(
        consent: c.sourceFor(u), localEngine: _OnDevice());
    expect(await ok.availability(), ReadAlongAvailability.available);
    final cloud = await createReadAlongService(
        consent: c.sourceFor(u), localEngine: _Cloud());
    expect(await cloud.availability(), ReadAlongAvailability.unsupported);
    expect(ReadAlongTexts.guardianTerms, contains('不上传'));
  });
}

class _Cloud extends _OnDevice {
  @override
  bool get runsOnDevice => false;
}
