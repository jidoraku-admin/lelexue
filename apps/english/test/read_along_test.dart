import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/read_along.dart';

class FakeRecorder implements Recorder {
  FakeRecorder(this.perm);
  final MicPermission perm;
  final log = <String>[];
  @override
  Future<MicPermission> requestPermission() async => perm;
  @override
  Future<void> start() async => log.add('start');
  @override
  Future<String> stop() async {
    log.add('stop');
    return '/tmp/r${log.length}.m4a';
  }

  @override
  Future<void> play(String path) async => log.add('play');
  @override
  Future<void> discard(String path) async => log.add('discard');
}

void main() {
  test('完整流程：录音、回放、自检，进入下一词直至结束', () async {
    final r = FakeRecorder(MicPermission.granted);
    final s = ReadAlongSession(words: ['hello', 'hi'], recorder: r);
    expect(await s.startRecording(), isTrue);
    await s.stopRecording();
    await s.playBack();
    await s.submitSelfCheck(SelfCheck.soundsOk);
    expect(s.currentWord, 'hi');
    expect(s.stage, ReadAlongStage.listenModel);
    await s.startRecording();
    await s.stopRecording();
    await s.playBack();
    await s.submitSelfCheck(SelfCheck.soundsOk);
    expect(s.finished, isTrue);
    expect(s.currentWord, isNull);
    expect(s.checks.length, 2);
    expect(r.log.where((e) => e == 'discard').length, 2);
  });

  test('再试一次：同一词重录，旧录音被丢弃', () async {
    final r = FakeRecorder(MicPermission.granted);
    final s = ReadAlongSession(words: ['hello'], recorder: r);
    await s.startRecording();
    await s.stopRecording();
    await s.playBack();
    await s.submitSelfCheck(SelfCheck.tryAgain);
    expect(s.index, 0);
    expect(s.stage, ReadAlongStage.listenModel);
    expect(s.checks, isEmpty);
    expect(r.log.last, 'discard');
  });

  test('权限被拒：不开始录音，停留在示范阶段', () async {
    final r = FakeRecorder(MicPermission.denied);
    final s = ReadAlongSession(words: ['hello'], recorder: r);
    expect(await s.startRecording(), isFalse);
    expect(s.stage, ReadAlongStage.listenModel);
    expect(r.log, isEmpty);
  });

  test('阶段乱序调用被忽略；中途退出丢弃录音', () async {
    final r = FakeRecorder(MicPermission.granted);
    final s = ReadAlongSession(words: ['hello'], recorder: r);
    await s.stopRecording();
    await s.playBack();
    await s.submitSelfCheck(SelfCheck.soundsOk);
    expect(r.log, isEmpty);
    await s.startRecording();
    await s.stopRecording();
    await s.abort();
    expect(r.log.last, 'discard');
  });

  test('空词表不开始', () async {
    final s = ReadAlongSession(
      words: [],
      recorder: FakeRecorder(MicPermission.granted),
    );
    expect(await s.startRecording(), isFalse);
    expect(s.currentWord, isNull);
  });
}
