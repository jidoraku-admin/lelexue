import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/dictation_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/dictation.dart';

/// 听写页（EN-T-292）：听音、写在纸上、翻卡自己对照。不计时、不打分、不收集书写。
class DictationPage extends StatefulWidget {
  const DictationPage({
    super.key,
    required this.unitCode,
    this.unitAsset = 'assets/data/pep/unit1.json',
    this.wrongWords = const {},
  });

  final String unitCode;
  final String unitAsset;

  /// 本单元「练」中答错过的词，优先入组。
  final Set<String> wrongWords;

  @override
  State<DictationPage> createState() => _DictationPageState();
}

class _DictationPageState extends State<DictationPage> {
  final _speech = SpeechPlayer();
  late final _store = DictationStore(unitCode: widget.unitCode);
  DictationSession? _session;
  bool _flipped = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final unit = jsonDecode(
      await englishBundle.loadString(widget.unitAsset),
    ) as Map<String, dynamic>;
    final audio = jsonDecode(
      await englishBundle.loadString('assets/audio/audio_index.json'),
    ) as Map<String, dynamic>;
    final pool = buildDictationPool(unit, audio.keys.toSet());
    if (pool.isEmpty) {
      if (mounted) setState(() => _ready = true);
      return;
    }
    final byText = {for (final e in pool) e.text: e};
    final saved = await _store.load();
    DictationSession? s;
    if (saved != null &&
        saved.texts.every(byText.containsKey) &&
        saved.queue.every((i) => i >= 0 && i < saved.texts.length) &&
        saved.position < saved.queue.length) {
      s = DictationSession(
        [for (final t in saved.texts) byText[t]!],
        queue: [...saved.queue],
      )..position = saved.position;
    }
    s ??= DictationSession(
      pickDictationSet(pool, preferred: widget.wrongWords),
    );
    if (!mounted) return;
    setState(() {
      _session = s;
      _ready = true;
    });
    _speak();
  }

  void _speak() {
    final c = _session?.current;
    if (c != null) _speech.speak(c.text);
  }

  Future<void> _answer(bool retry) async {
    final s = _session!;
    s.next(retry: retry);
    if (s.done) {
      await _store.clear();
    } else {
      await _store.save([for (final e in s.items) e.text], s.queue, s.position);
    }
    if (!mounted) return;
    setState(() => _flipped = false);
    _speak();
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    Widget body;
    if (!_ready) {
      body = const Center(child: CircularProgressIndicator());
    } else if (s == null) {
      body = const Center(child: Text('这个单元暂时没有可听写的内容。'));
    } else if (s.done) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '今天写了 ${s.writtenCount} 个',
              key: const Key('dictation-done'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('dictation-back'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('返回'),
            ),
          ],
        ),
      );
    } else {
      final c = s.current!;
      body = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('拿出纸和笔，听一听，写下来'),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                OutlinedButton.icon(
                  key: const Key('dictation-replay'),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('再听一遍'),
                  onPressed: () => _speech.speak(c.text),
                ),
                OutlinedButton.icon(
                  key: const Key('dictation-slow'),
                  icon: const Icon(Icons.slow_motion_video),
                  label: const Text('慢速听'),
                  onPressed: () => _speech.speakSlow(c.text),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (!_flipped)
              FilledButton(
                key: const Key('dictation-flip'),
                onPressed: () => setState(() => _flipped = true),
                child: const Text('翻卡'),
              )
            else ...[
              Card(
                key: const Key('dictation-card'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        c.text,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(c.zh),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                children: [
                  FilledButton.tonal(
                    key: const Key('dictation-right'),
                    onPressed: () => _answer(false),
                    child: const Text('我写对了'),
                  ),
                  FilledButton.tonal(
                    key: const Key('dictation-retry'),
                    onPressed: () => _answer(true),
                    child: const Text('再练一次'),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('听写')),
      body: body,
    );
  }
}
