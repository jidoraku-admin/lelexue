// PH-IN-185：播放抛错、或 4 秒内没开始播放，都要上报 AudioFailureReporter（共通 #8685），不再静默。
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/audio/audio_guard.dart';
import 'package:shared/audio/audio_failure.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(AudioFailureReporter.resetForTest);

  test('start 抛错 → 上报一次', () async {
    await guardedPlay(
      what: '音效 a',
      start: () async => throw StateError('boom'),
      states: const Stream.empty(),
    );
    expect(AudioFailureReporter.failures, hasLength(1));
    expect(AudioFailureReporter.failures.single, contains('音效 a'));
  });

  test('开始播放后不上报', () async {
    final c = StreamController<PlayerState>.broadcast();
    await guardedPlay(
      what: '音效 b',
      start: () async => c.add(PlayerState.playing),
      states: c.stream,
      timeout: const Duration(milliseconds: 50),
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(AudioFailureReporter.failures, isEmpty);
    await c.close();
  });

  test('超时一直没开始播放（Web 404 不抛错）→ 上报', () async {
    final c = StreamController<PlayerState>.broadcast();
    await guardedPlay(
      what: '音效 c',
      start: () async {},
      states: c.stream,
      timeout: const Duration(milliseconds: 50),
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(AudioFailureReporter.failures.single, contains('没有按时开始播放'));
    await c.close();
  });
}
