import 'package:flutter_test/flutter_test.dart';
import 'package:shared/read_along/read_along.dart';

class _Engine implements ReadAlongEngine {
  _Engine({this.onDevice = true, this.ready = true, this.text = ''});
  final bool onDevice;
  final bool ready;
  final String text;
  int listens = 0;
  @override
  bool get runsOnDevice => onDevice;
  @override
  Future<bool> isOfflineReady() async => ready;
  @override
  Future<String> listenOnce({required Duration timeout}) async {
    listens++;
    return text;
  }
}

class _Consent implements ReadAlongConsentSource {
  _Consent(this.ok);
  final bool ok;
  @override
  Future<bool> hasGuardianConsent() async => ok;
}

void main() {
  test('scoreTenths: 完全一致 10，忽略大小写与标点', () {
    expect(scoreTenths('I like apples.', 'i LIKE apples'), 10);
  });
  test('scoreTenths: 漏读与读错会降低，空识别为 0', () {
    expect(scoreTenths('I like red apples', 'I like apples'), 8);
    expect(scoreTenths('I like apples', 'you hate pears'), 0);
    expect(scoreTenths('I like apples', ''), 0);
  });
  test('档位：最低档也是鼓励', () {
    expect(ReadAlongResult.fromTenths(9).tier, ReadAlongTier.great);
    expect(ReadAlongResult.fromTenths(5).tier, ReadAlongTier.good);
    expect(ReadAlongResult.fromTenths(0).tier, ReadAlongTier.keepTrying);
    expect(ReadAlongResult.fromTenths(99).matchTenths, 10);
    expect(ReadAlongTexts.encouragement.length, ReadAlongTier.values.length);
  });
  test('无引擎（如 Web 无本机模型）：不可用，返回 null', () async {
    final s = ReadAlongService(consent: _Consent(true));
    expect(await s.availability(), ReadAlongAvailability.unsupported);
    expect(await s.scoreSentence('hello'), isNull);
  });
  test('云端引擎被拒绝，不会被调用', () async {
    final e = _Engine(onDevice: false, text: 'hello');
    final s = ReadAlongService(engine: e, consent: _Consent(true));
    expect(await s.availability(), ReadAlongAvailability.unsupported);
    expect(await s.scoreSentence('hello'), isNull);
    expect(e.listens, 0);
  });
  test('未授权不录音', () async {
    final e = _Engine(text: 'hello');
    final s = ReadAlongService(engine: e, consent: _Consent(false));
    expect(await s.availability(), ReadAlongAvailability.notAuthorized);
    expect(await s.scoreSentence('hello'), isNull);
    expect(e.listens, 0);
  });
  test('离线包未就绪不回退云端', () async {
    final e = _Engine(ready: false);
    final s = ReadAlongService(engine: e, consent: _Consent(true));
    expect(await s.availability(), ReadAlongAvailability.offlineUnavailable);
    expect(await s.scoreSentence('hello'), isNull);
    expect(e.listens, 0);
  });
  test('正常评分只回像几成与档位', () async {
    final e = _Engine(text: 'I like apples');
    final s = ReadAlongService(engine: e, consent: _Consent(true));
    final r = await s.scoreSentence('I like apples.');
    expect(r!.matchTenths, 10);
    expect(r.tier, ReadAlongTier.great);
    expect(e.listens, 1);
  });
}
