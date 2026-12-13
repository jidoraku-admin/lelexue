import 'package:material_ui/material_ui.dart';

import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/read_along.dart';
import '../domain/unit.dart';

/// 当前构建没有接入麦克风插件时使用：一律视为权限未开，页面给出提示，不影响其他学习。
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

/// 跟读：游戏大厅入口，加载单元词表后逐词跟读（WBS 16.4）。录音只在本机，自检后丢弃，不评分。
class ReadAlongGamePage extends StatefulWidget {
  const ReadAlongGamePage({
    super.key,
    required this.assetPath,
    this.recorder = const UnavailableRecorder(),
    this.maxWords = 5,
  });

  final String assetPath;
  final Recorder recorder;
  final int maxWords;

  @override
  State<ReadAlongGamePage> createState() => _ReadAlongGamePageState();
}

class _ReadAlongGamePageState extends State<ReadAlongGamePage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('跟读')),
      body: FutureBuilder<Unit>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final words = snapshot.data!.words
              .map((w) => w.en)
              .take(widget.maxWords)
              .toList();
          if (words.isEmpty) return const Center(child: Text('暂无单词'));
          return ReadAlongPage(
            session: ReadAlongSession(words: words, recorder: widget.recorder),
          );
        },
      ),
    );
  }
}

/// 逐词跟读页面：听示范 → 录音 → 回放 → 自检。
class ReadAlongPage extends StatefulWidget {
  const ReadAlongPage({super.key, required this.session});

  final ReadAlongSession session;

  @override
  State<ReadAlongPage> createState() => _ReadAlongPageState();
}

class _ReadAlongPageState extends State<ReadAlongPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  bool _denied = false;

  ReadAlongSession get _s => widget.session;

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

  @override
  Widget build(BuildContext context) {
    if (_s.finished) {
      return Center(
        key: const Key('read-along-done'),
        child: Text('跟读完成，共 ${_s.checks.length} 个词。'),
      );
    }
    final word = _s.currentWord!;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${_s.index + 1} / ${_s.words.length}'),
          const SizedBox(height: 16),
          Text(word, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 24),
          ..._controls(),
          if (_denied)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                '麦克风暂时不能用，可以先听示范，其他学习不受影响。',
                key: Key('read-along-denied'),
              ),
            ),
        ],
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
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('read-along-record'),
            onPressed: () => _run(() async {
              final ok = await _s.startRecording();
              _denied = !ok;
            }),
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
            key: const Key('read-along-play'),
            onPressed: () => _run(_s.playBack),
            child: const Text('听自己的录音'),
          ),
        ];
      case ReadAlongStage.selfCheck:
        return [
          const Text('听起来怎么样？'),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('read-along-ok'),
            onPressed: () => _run(() => _s.submitSelfCheck(SelfCheck.soundsOk)),
            child: const Text('听起来可以'),
          ),
          const SizedBox(height: 8),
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
