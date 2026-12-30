import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/dictation_store.dart';
import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../data/speech_player.dart';
import '../domain/dictation.dart';
import 'english_settlement.dart';

/// 听写页（EN-T-292）：听音、写在纸上、翻卡自己对照。不计时、不打分、不收集书写。
class DictationPage extends StatefulWidget {
  const DictationPage({
    super.key,
    required this.unitCode,
    this.unitAsset,
    this.wrongWords = const {},
  });

  final String unitCode;

  /// 单元数据文件；缺省取当前册的第一个单元（独立入口与测试用）。
  final String? unitAsset;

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

  /// 本题已听遍数；听满两遍才可翻卡看原文（S-76-a、EN-T-467）。
  int _played = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final unit = jsonDecode(
      await englishBundle.loadString(widget.unitAsset ?? firstUnitAssetPath()),
    ) as Map<String, dynamic>;
    final audio = jsonDecode(
      await englishBundle.loadString(englishAudioIndexPath()),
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
    if (c == null) return;
    _played++;
    _speech.speak(c.text);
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
    setState(() {
      _flipped = false;
      _played = 0;
    });
    _speak();
  }

  Future<void> _replay() async {
    final unit = jsonDecode(
      await englishBundle.loadString(widget.unitAsset ?? firstUnitAssetPath()),
    ) as Map<String, dynamic>;
    final audio = jsonDecode(
      await englishBundle.loadString(englishAudioIndexPath()),
    ) as Map<String, dynamic>;
    final pool = buildDictationPool(unit, audio.keys.toSet());
    if (pool.isEmpty || !mounted) return;
    setState(() {
      _session = DictationSession(
        pickDictationSet(pool, preferred: widget.wrongWords),
      );
      _flipped = false;
      _played = 0;
    });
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
      body = const LxLoadingView();
    } else if (s == null) {
      body = const Center(child: Text('这个单元暂时没有可听写的内容。'));
    } else if (s.done) {
      return EnglishSettlement(
        key: const Key('dictation-done'),
        firstTryCorrect: s.firstTryCorrect,
        total: s.items.length,
        learned: [
          for (final e in s.items)
            SettlementLearnedItem(title: e.text, explanation: e.zh),
        ],
        onReplay: _replay,
        onBack: () => Navigator.of(context).pop(),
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
                LxButton.secondary(
                  key: const Key('dictation-replay'),
                  expand: false,
                  label: '再听一遍',
                  onPressed: () => setState(_speak),
                ),
                LxButton.secondary(
                  key: const Key('dictation-slow'),
                  expand: false,
                  label: '慢速听',
                  onPressed: () => setState(() {
                    _played++;
                    _speech.speakSlow(c.text);
                  }),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (!_flipped) ...[
              if (englishCaptions.enabled &&
                  !englishCaptions.canReveal(_played))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '再听 ${englishCaptions.requiredPlays - _played} 遍后可翻卡',
                    key: const Key('dictation-listen-more'),
                  ),
                ),
              LxButton.primary(
                key: const Key('dictation-flip'),
                label: '翻卡',
                onPressed:
                    englishCaptions.enabled &&
                        !englishCaptions.canReveal(_played)
                    ? null
                    : () => setState(() => _flipped = true),
              ),
            ] else ...[
              LxCard(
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
                  LxButton.primary(
                    key: const Key('dictation-right'),
                    expand: false,
                    label: '我写对了',
                    onPressed: () => _answer(false),
                  ),
                  LxButton.secondary(
                    key: const Key('dictation-retry'),
                    expand: false,
                    label: '再练一次',
                    onPressed: () => _answer(true),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('听写'),
        actions: [englishReportButton(gameId: 'dictation')],
      ),
      body: body,
    );
  }
}
