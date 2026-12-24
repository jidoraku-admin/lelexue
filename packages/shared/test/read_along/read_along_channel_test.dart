import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/read_along/read_along_channel.dart';

class _Yes implements ReadAlongConsentSource {
  @override
  Future<bool> hasGuardianConsent() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ch = MethodChannel(ReadAlongChannelEngine.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void mock(Future<Object?> Function(MethodCall) h) =>
      messenger.setMockMethodCallHandler(ch, h);
  tearDown(() => messenger.setMockMethodCallHandler(ch, null));

  test('无原生实现返回 null', () async {
    expect(await ReadAlongChannelEngine.create(forceWeb: false), isNull);
  });

  test('Web 不走通道', () async {
    mock((_) async => true);
    expect(await ReadAlongChannelEngine.create(forceWeb: true), isNull);
  });

  test('原生回答非本机识别时不启用', () async {
    mock((c) async => c.method == 'isOnDevice' ? false : null);
    expect(await ReadAlongChannelEngine.create(forceWeb: false), isNull);
  });

  test('本机识别可评分', () async {
    mock((c) async {
      switch (c.method) {
        case 'isOnDevice':
        case 'isOfflineReady':
          return true;
        case 'listenOnce':
          expect((c.arguments as Map)['timeoutMs'], 8000);
          return 'I like apples';
      }
      return null;
    });
    final e = await ReadAlongChannelEngine.create(forceWeb: false);
    expect(e, isNotNull);
    final r = await ReadAlongService(engine: e, consent: _Yes())
        .scoreSentence('I like apples');
    expect(r!.matchTenths, 10);
    expect(r.tier, ReadAlongTier.great);
  });

  test('识别出错回空文本，评分为鼓励档', () async {
    mock((c) async {
      if (c.method == 'listenOnce') throw PlatformException(code: 'x');
      return true;
    });
    final e = await ReadAlongChannelEngine.create(forceWeb: false);
    final r = await ReadAlongService(engine: e, consent: _Yes())
        .scoreSentence('hello');
    expect(r!.tier, ReadAlongTier.keepTrying);
  });
}
