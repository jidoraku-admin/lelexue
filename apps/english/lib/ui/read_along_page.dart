import 'package:material_ui/material_ui.dart';

import '../data/speech_player.dart';
import '../domain/read_along.dart';

/// 平台还没有接入录音插件时的默认录音器：权限视为被拒，不影响其他学习。
class UnavailableRecorder implements Recorder {
  const UnavailableRecorder();

  @override
  Future<MicPermission> requestPermission() async => MicPermission.denied;
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => '';
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> discard(String path) async {}
}

/// 逐词跟读页（WBS 16.4，EN-T-215）：听示范 → 录音 → 回放 → 自检；不评分、不上传。
class ReadAlongPage extends StatefulWidget {
  const ReadAlongPage({
    super.key,
    required this.words,
    this.recorder = const UnavailableRecorder(),
  });

  final List<String> words;
  final Recorder recorder;

  @override
  State<ReadAlongPage> createState() => _ReadAlongPageState();
}

class _ReadAlongPageState extends State<ReadAlongPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late final ReadAlongSession _s = ReadAlongSession(
    words: widget.words,
    recorder: widget.recorder,
  );
  String? _notice;

  @override
  void dispose() {
    _s.abort();
    _speech.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    await action();
    if (mounted) setState(() {});
  }

  Future<void> _record() async {
    final ok = await _s.startRecording();
    _notice = ok ? null : '没有麦克风权限，先听示范音，其他学习不受影响。';
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final word = _s.currentWord;
    return Scaffold(
      appBar: AppBar(title: const Text('跟读练习')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: word == null
            ? Center(
                key: const Key('read-along-done'),
                child: Text(widget.words.isEmpty ? '没有可跟读的单词' : '跟读完成，真棒！'),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    word,
                    key: const Key('read-along-word'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  ..._controls(),
                  if (_notice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _notice!,
                        key: const Key('read-along-notice'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text('录音只保存在本机，自检后立即删除，不上传。'),
                ],
              ),
      ),
    );
  }

  List<Widget> _controls() {
    switch (_s.stage) {
      case ReadAlongStage.listenModel:
        return [
          OutlinedButton(
            key: const Key('read-along-model'),
            onPressed: () => _speech.speak(_s.currentWord!),
            child: const Text('听示范'),
          ),
          FilledButton(
            key: const Key('read-along-record'),
            onPressed: _record,
            child: const Text('开始录音'),
          ),
        ];
      case ReadAlongStage.recording:
        return [
          FilledButton(
            key: const Key('read-along-stop'),
            onPressed: () => _run(_s.stopRecording),
            child: const Text('停止录音'),
          ),
        ];
      case ReadAlongStage.playback:
        return [
          FilledButton(
            key: const Key('read-along-playback'),
            onPressed: () => _run(_s.playBack),
            child: const Text('听自己的录音'),
          ),
        ];
      case ReadAlongStage.selfCheck:
        return [
          const Text('听起来像示范音吗？', textAlign: TextAlign.center),
          FilledButton(
            key: const Key('read-along-ok'),
            onPressed: () => _run(() => _s.submitSelfCheck(SelfCheck.soundsOk)),
            child: const Text('听起来可以'),
          ),
          OutlinedButton(
            key: const Key('read-along-retry'),
            onPressed: () => _run(() => _s.submitSelfCheck(SelfCheck.tryAgain)),
            child: const Text('再试一次'),
          ),
        ];
      case ReadAlongStage.done:
        return const [];
    }
  }
}
