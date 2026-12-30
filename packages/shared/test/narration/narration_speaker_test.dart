import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/audio/audio_failure.dart';
import 'package:shared/narration/device_voice.dart';
import 'package:shared/narration/narration_speaker.dart';

class _Voice implements DeviceVoice {
  _Voice({this.has = true, this.start = true, this.errorCode});
  final bool has;
  final bool start;
  final String? errorCode;
  final said = <String>[];
  int stops = 0;
  @override
  bool get supported => has;
  @override
  void speak(String text,
      {required String lang,
      required void Function() onStart,
      required void Function(String? code) onError}) {
    said.add(text);
    if (errorCode != null) onError(errorCode);
    if (start) onStart();
  }

  @override
  void stop() => stops++;
}

class _Clips implements NarrationClips {
  _Clips(this.has, {this.spoken});
  final bool has;
  final String? spoken;
  final preloaded = <String>[];
  @override
  Future<String?> spokenFor(String text) async => spoken;
  @override
  Future<void> preload(String text) async => preloaded.add(text);
  final played = <String>[];
  @override
  Future<bool> play(String text) async {
    if (has) played.add(text);
    return has;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(AudioFailureReporter.resetForTest);

  test('正常开始朗读：不报失败', () {
    fakeAsync((a) {
      final v = _Voice();
      NarrationSpeaker(voice: v).speak('36−12 等于多少');
      a.elapse(const Duration(seconds: 5));
      expect(v.said, ['36−12 等于多少']);
      expect(AudioFailureReporter.failures, isEmpty);
    });
  });

  test('4 秒没出声（没有中文语音）：提示', () {
    fakeAsync((a) {
      final v = _Voice(start: false);
      NarrationSpeaker(voice: v).speak('一二三四五六七八九十十一十二十三');
      a.elapse(const Duration(seconds: 3));
      expect(AudioFailureReporter.failures, isEmpty);
      a.elapse(const Duration(seconds: 2));
      expect(AudioFailureReporter.failures, hasLength(1));
      expect(AudioFailureReporter.failures.single, contains('4 秒内没有开始朗读'));
    });
  });

  test('浏览器报错（如 synthesis-failed）：提示，被打断不算', () {
    fakeAsync((a) {
      NarrationSpeaker(voice: _Voice(errorCode: 'interrupted')).speak('甲');
      a.elapse(const Duration(seconds: 5));
      expect(AudioFailureReporter.failures, isEmpty);
      NarrationSpeaker(voice: _Voice(errorCode: 'synthesis-failed')).speak('乙');
      expect(AudioFailureReporter.failures.single, contains('synthesis-failed'));
    });
  });

  test('本机没有朗读对象：supported 为 false；硬点 speak 也提示', () {
    final s = NarrationSpeaker(voice: _Voice(has: false));
    expect(s.supported, isFalse);
    s.speak('丙');
    expect(AudioFailureReporter.failures, hasLength(1));
  });

  test('下一句或停止后，上一句的计时作废', () {
    fakeAsync((a) {
      final v = _Voice(start: false);
      final s = NarrationSpeaker(voice: v)..speak('甲');
      s.stop();
      a.elapse(const Duration(seconds: 5));
      expect(AudioFailureReporter.failures, isEmpty);
    });
  });

  test('有配音先播配音，没有才退回设备朗读', () {
    fakeAsync((a) {
      final v = _Voice();
      final c = _Clips(true);
      NarrationSpeaker(voice: v, clips: c).speak('有配音');
      a.flushMicrotasks();
      expect(c.played, ['有配音']);
      expect(v.said, isEmpty);
      final v2 = _Voice();
      NarrationSpeaker(voice: v2, clips: _Clips(false)).speak('没配音');
      a.flushMicrotasks();
      expect(v2.said, ['没配音']);
    });
  });

  test('没有配音但有念法：浏览器语音读念法，不读原文', () {
    fakeAsync((a) {
      final v = _Voice();
      NarrationSpeaker(voice: v, clips: _Clips(false, spoken: 'v 等于 s 除以 t')).speak('v = s / t');
      a.flushMicrotasks();
      expect(v.said, ['v 等于 s 除以 t']);
    });
  });

  test('进屏预加载：把当前屏和下一屏的文字交给配音', () {
    final c = _Clips(true);
    NarrationSpeaker(voice: _Voice(), clips: c).preload(['这屏', '下一屏']);
    expect(c.preloaded, ['这屏', '下一屏']);
  });
}
