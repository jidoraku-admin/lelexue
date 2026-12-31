import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/narration/device_voice.dart';
import 'package:shared/narration/narration_speaker.dart';
import 'package:shared/narration/packaged_clips.dart';

class _Bundle extends AssetBundle {
  _Bundle(this.files);
  final Map<String, String> files;
  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw FlutterError('no asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async =>
      parser(await loadString(key));
}

class _Backend implements NarrationClipBackend {
  final played = <String>[];
  Object? failWith;
  int stops = 0;
  @override
  Future<void> play(String assetKey) async {
    if (failWith != null) throw failWith!;
    played.add(assetKey);
  }

  @override
  Future<void> stop() async => stops++;
}

class _Voice implements DeviceVoice {
  final said = <String>[];
  @override
  bool get supported => true;
  @override
  void speak(
    String text, {
    required String lang,
    required void Function() onStart,
    required void Function(String? code) onError,
  }) {
    said.add(text);
    onStart();
  }

  @override
  void stop() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(AudioFailureReporter.resetForTest);

  test('指纹与 export_narration.py 一致（sha1 前 16 位）', () {
    // python3: hashlib.sha1('灯灯'.encode()).hexdigest()[:16]
    expect(narrationFingerprint('abc'), 'a9993e364706816a');
    expect(narrationFingerprint('abc'), hasLength(16));
    expect(narrationFingerprint('子轩'), isNot(narrationFingerprint('灯灯')));
  });

  const text = '1 km = 1000 m';
  final fp = narrationFingerprint(text);
  PackagedNarrationClips make(_Bundle b, _Backend be) =>
      PackagedNarrationClips(bundle: b, subject: 'physics', backend: be);

  test('有登记的配音：按指纹播放对应 mp3，不走设备朗读', () async {
    final be = _Backend();
    final c = make(
      _Bundle({'assets/narration/physics/manifest.json': '{"$fp":"$fp.mp3"}'}),
      be,
    );
    expect(await c.play(text), isTrue);
    expect(be.played, ['assets/narration/physics/$fp.mp3']);
  });

  test('没登记（文字改了指纹变了）：返回 false，不播旧稿', () async {
    final be = _Backend();
    final c = make(
      _Bundle({'assets/narration/physics/manifest.json': '{"$fp":"$fp.mp3"}'}),
      be,
    );
    expect(await c.play('1 km = 1001 m'), isFalse);
    expect(be.played, isEmpty);
  });

  test('没有 manifest 资源：返回 false，不抛错', () async {
    final c = make(_Bundle({}), _Backend());
    expect(await c.play(text), isFalse);
  });

  test('manifest 不是合法 JSON：当作没有配音', () async {
    final c = make(
      _Bundle({'assets/narration/physics/manifest.json': 'not json'}),
      _Backend(),
    );
    expect(await c.play(text), isFalse);
  });

  test('NarrationSpeaker：有配音就播配音，设备不出声', () async {
    final v = _Voice();
    final be = _Backend();
    final s = NarrationSpeaker(
      voice: v,
      clips: make(
        _Bundle({
          'assets/narration/physics/manifest.json': '{"$fp":"$fp.mp3"}',
        }),
        be,
      ),
    );
    s.speak(text);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(be.played, hasLength(1));
    expect(v.said, isEmpty);
  });

  test('NarrationSpeaker：没配音退回设备朗读，念「念法」而不是原文', () async {
    final v = _Voice();
    final s = NarrationSpeaker(
      voice: v,
      clips: make(
        _Bundle({
          'assets/narration/physics/manifest.json': '{}',
          'assets/narration/physics/spoken.json': '{"$fp":"一千米 等于 一千米"}',
        }),
        _Backend(),
      ),
    );
    s.speak(text);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(v.said, ['一千米 等于 一千米']);
  });

  test('NarrationSpeaker：播放器抛错也退回设备朗读', () async {
    final v = _Voice();
    final be = _Backend()..failWith = StateError('boom');
    final s = NarrationSpeaker(
      voice: v,
      clips: make(
        _Bundle({
          'assets/narration/physics/manifest.json': '{"$fp":"$fp.mp3"}',
        }),
        be,
      ),
    );
    s.speak(text);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(v.said, [text]);
  });

  test('stop 停掉播放器', () async {
    final be = _Backend();
    final s = NarrationSpeaker(voice: _Voice(), clips: make(_Bundle({}), be));
    s.stop();
    expect(be.stops, 1);
  });
}
