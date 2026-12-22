import 'package:flutter_test/flutter_test.dart';
import 'package:shared/media/audio_media_config.dart';

void main() {
  tearDown(() => AudioMediaConfig.baseUrl = '');

  test('无前缀：只有包内资源', () {
    AudioMediaConfig.baseUrl = '';
    expect(AudioMediaConfig.resolveRemote('audio/a.mp3'), isNull);
    final c = AudioMediaConfig.candidates('audio/a.mp3');
    expect(c.length, 1);
    expect(c.single.isRemote, isFalse);
    expect(c.single.assetPath, 'audio/a.mp3');
  });

  test('有前缀：先远程后包内', () {
    AudioMediaConfig.baseUrl = 'https://cdn.example.com/m';
    final c = AudioMediaConfig.candidates('audio/a.mp3');
    expect(c.length, 2);
    expect(c[0].uri.toString(), 'https://cdn.example.com/m/audio/a.mp3');
    expect(c[1].assetPath, 'audio/a.mp3');
  });

  test('前缀加相对路径：斜杠与 assets/ 前缀归一', () {
    AudioMediaConfig.baseUrl = 'https://cdn.example.com/m/';
    expect(AudioMediaConfig.resolveRemote('/audio/a.mp3').toString(),
        'https://cdn.example.com/m/audio/a.mp3');
    expect(AudioMediaConfig.resolveRemote('assets/audio/a.mp3').toString(),
        'https://cdn.example.com/m/audio/a.mp3');
  });

  test('绝对地址原样返回，且不回退包内', () {
    final c = AudioMediaConfig.candidates('https://x.com/a.mp3');
    expect(c.length, 1);
    expect(c.single.uri.toString(), 'https://x.com/a.mp3');
  });

  test('回退：远程失败后读包内资源', () async {
    AudioMediaConfig.baseUrl = 'https://cdn.example.com/m';
    final tried = <String>[];
    final r = await AudioMediaConfig.loadWithFallback<String>('audio/a.mp3',
        (s) async {
      tried.add(s.isRemote ? 'remote' : 'bundled');
      if (s.isRemote) throw Exception('404');
      return 'ok';
    });
    expect(r, 'ok');
    expect(tried, ['remote', 'bundled']);
  });

  test('全部失败抛出错误；换前缀只改配置', () async {
    AudioMediaConfig.baseUrl = 'https://cdn.example.com/m';
    await expectLater(
        AudioMediaConfig.loadWithFallback<int>(
            'a.mp3', (s) async => throw Exception('x')),
        throwsException);
    AudioMediaConfig.baseUrl = 'https://other.example.com/';
    expect(AudioMediaConfig.resolveRemote('a.mp3').toString(),
        'https://other.example.com/a.mp3');
  });
}
