import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/dictation_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/dictation.dart';

/// 英语听写（EN-T-292）：听、纸上写、翻卡自己对照。不计时、不打分、不录音。
class DictationPage extends StatefulWidget {
  const DictationPage({super.key, required this.assetPath, this.unitCode});

  final String assetPath;
  final String? unitCode;

  @override
  State<DictationPage> createState() => _DictationPageState();
}

class _Loaded {
  _Loaded(this.items, this.session, this.store);
  final Map<String, DictationItem> items;
  final DictationSession session;
  final DictationStore store;
}

class _DictationPageState extends State<DictationPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late final Future<_Loaded> _future = _load();
  bool _flipped = false;
  bool _finished = false;
  String? _spoken;

  Future<_Loaded> _load() async {
    final json = jsonDecode(
      await englishBundle.loadString(widget.assetPath),
    ) as Map<String, dynamic>;
    final pool = <DictationItem>[
      for (final w in (json['words'] as List))
        DictationItem(
          (w as Map)['en'] as String,
          w['zh'] as String,
          isSentence: false,
        ),
      for (final s in (json['sentences'] as List))
        if (dictatableSentence(s as String))
          DictationItem(s, '', isSentence: true),
    ];
    final audio = <String>{
      for (final e in pool)
        if (await _speech.hasAudio(e.en)) e.en,
    };
    final byEn = {for (final e in pool) e.en: e};
    final store = DictationStore(
      unitCode: widget.unitCode ?? json['unit']?.toString() ?? 'unit',
    );
    var session = await store.load();
    if (session != null &&
        (session.done || !session.queue.every(audio.contains))) {
      session = null;
    }
    if (session == null) {
      final group = buildDictationGroup(pool, hasAudio: audio.contains);
      session = DictationSession([for (final e in group) e.en]);
      await store.save(session);
    }
    return _Loaded(byEn, session, store);
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  Future<void> _answer(_Loaded d, {required bool again}) async {
    setState(() {
      again ? d.session.markAgain() : d.session.markRight();
      _flipped = false;
      _spoken = null;
    });
    if (d.session.done) {
      await d.store.complete();
      if (mounted) setState(() => _finished = true);
    } else {
      await d.store.save(d.session);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('听写')),
      body: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('听写暂时打不开'));
          final d = snap.data;
          if (d == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_finished || d.session.queue.isEmpty) return _summary(d);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _question(d),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _summary(_Loaded d) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '今天写了 ${d.session.groupSize} 个',
          key: const ValueKey<String>('dictation-summary'),
          style: const TextStyle(fontSize: 24),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('好的'),
        ),
      ],
    ),
  );

  Widget _question(_Loaded d) {
    final s = d.session;
    final item = d.items[s.current]!;
    if (_spoken != item.en) {
      _spoken = item.en;
      _speech.speak(item.en);
    }
    final shown = s.pos < s.groupSize ? s.pos + 1 : s.groupSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '第 $shown 个',
          key: const ValueKey<String>('dictation-index'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 12),
        if (!_flipped) ...[
          const Text(
            '拿出纸和笔，听一听，写下来',
            key: ValueKey<String>('dictation-prompt'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                key: const ValueKey<String>('dictation-replay'),
                icon: const Icon(Icons.volume_up),
                label: const Text('再听一遍'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(140, 48),
                ),
                onPressed: () => _speech.speak(item.en),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('dictation-slow'),
                icon: const Icon(Icons.slow_motion_video),
                label: const Text('慢速听'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(140, 48),
                ),
                onPressed: () => _speech.speakSlow(item.en),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const ValueKey<String>('dictation-flip'),
            style: FilledButton.styleFrom(minimumSize: const Size(160, 52)),
            onPressed: () => setState(() => _flipped = true),
            child: const Text('翻卡'),
          ),
        ] else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    item.en,
                    key: const ValueKey<String>('dictation-answer'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 32),
                  ),
                  if (item.zh.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(item.zh, style: const TextStyle(fontSize: 18)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '对照一下，你写对了吗？',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                key: const ValueKey<String>('dictation-right'),
                style: FilledButton.styleFrom(minimumSize: const Size(160, 52)),
                onPressed: () => _answer(d, again: false),
                child: const Text('我写对了'),
              ),
              FilledButton(
                key: const ValueKey<String>('dictation-again'),
                style: FilledButton.styleFrom(minimumSize: const Size(160, 52)),
                onPressed: () => _answer(d, again: true),
                child: const Text('再练一次'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
