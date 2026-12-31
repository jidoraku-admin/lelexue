import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_narration_backend.dart';
import 'package:lelexue_math/learn/learn_speaker.dart';
import 'package:shared/narration/narration_speaker.dart';
import 'package:shared/narration/packaged_clips.dart';

class _Bundle extends AssetBundle {
  _Bundle(this.files);
  final Map<String, String> files;
  final loaded = <String>[];
  @override
  Future<ByteData> load(String key) async {
    loaded.add(key);
    final s = files[key];
    if (s == null) throw Exception('no asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

class _Backend implements NarrationClipBackend {
  final played = <String>[];
  @override
  Future<void> play(String assetKey) async => played.add(assetKey);
  @override
  Future<void> stop() async {}
}

void main() {
  setUp(MathAssetBundle.resetOrder);

  test('数学资源包：原路径读不到时按 hub 包路径读', () async {
    final parent = _Bundle({
      'packages/lelexue_math/assets/narration/math/manifest.json':
          '{"a":"a.mp3"}',
    });
    final b = MathAssetBundle(parent);
    expect(
      await b.loadString('assets/narration/math/manifest.json'),
      '{"a":"a.mp3"}',
    );
  });

  test('打包配音：清单里有这段文字就播 assets/narration/math/ 下的文件，没有就交给设备朗读', () async {
    const text = '小检查。一个正方体放在桌上，从上面看，看到的是什么形状？';
    final fp = narrationFingerprint(text);
    final backend = _Backend();
    final clips = PackagedNarrationClips(
      bundle: MathAssetBundle(
        _Bundle({'assets/narration/math/manifest.json': '{"$fp":"$fp.mp3"}'}),
      ),
      subject: 'math',
      backend: backend,
    );
    expect(await clips.play(text), isTrue);
    expect(backend.played, ['assets/narration/math/$fp.mp3']);
    expect(await clips.play('另一段没有配音的话'), isFalse);
  });

  test('清单为空（现在的状态）：找不到录音，退回设备朗读，不报错', () async {
    final clips = PackagedNarrationClips(
      bundle: MathAssetBundle(
        _Bundle({'assets/narration/math/manifest.json': '{}'}),
      ),
      subject: 'math',
      backend: _Backend(),
    );
    await clips.preload();
    expect(clips.hasClips, isFalse);
    expect(await clips.play('随便一段'), isFalse);
  });

  test('打包的 math 清单随包存在且是合法 JSON', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = await rootBundle.loadString(
      'assets/narration/math/manifest.json',
    );
    expect(jsonDecode(raw), isA<Map>());
  });

  test('喇叭：打包了配音就能放；没有配音又没有朗读能力的才不假装能读', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final sp = createDeviceSpeaker();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // 清单里已有补录的配音：能放配音，喇叭可用；空清单且无设备朗读时才不可用。
    expect(sp.supported, isTrue);
    expect(NarrationSpeaker().supported, isFalse);
  });
}
