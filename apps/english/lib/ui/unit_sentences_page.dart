import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'dart:convert';

import '../data/english_assets.dart';
import 'exam_hall_page.dart' show ExamHallPage;
import '../data/speech_player.dart';
import '../domain/sentence_blocks_adapter.dart';
import '../domain/unit_sentences.dart';
import 'sentence_blocks_page.dart';

/// 本单元重点句型（EN-T-453）：列出本单元要会说的句型，每条可慢速朗读，
/// 并可点进句子积木（拖拼）练一练。只放句型结构，不放课文原句。
class UnitSentencesPage extends StatefulWidget {
  const UnitSentencesPage({
    super.key,
    required this.unitCode,
    required this.assetPath,
  });

  final String unitCode;
  final String assetPath;

  @override
  State<UnitSentencesPage> createState() => _UnitSentencesPageState();
}

class _UnitSentencesPageState extends State<UnitSentencesPage> {
  final SpeechPlayer _speech = SpeechPlayer();
  late final Future<List<String>> _future = englishBundle
      .loadString(
        ExamHallPage.dataPathFor(widget.assetPath, 'unit_sentences.json'),
      )
      .then((raw) => parseUnitSentences(raw, widget.unitCode));

  Map<String, dynamic>? _unit;

  @override
  void initState() {
    super.initState();
    englishBundle.loadString(widget.assetPath).then((raw) {
      if (!mounted) return;
      setState(() => _unit = jsonDecode(raw) as Map<String, dynamic>);
    }, onError: (_) {});
  }

  bool _canPractice(String pattern) =>
      _unit != null &&
      sentenceBlocksItemsForPattern(_unit!, pattern).isNotEmpty;

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.unitCode} 本单元重点句型')),
      body: FutureBuilder<List<String>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return const LxEmptyState(message: '重点句型暂时打不开，请稍后再试');
          }
          final items = snap.data;
          if (items == null) return const SizedBox.expand();
          if (items.isEmpty) {
            return const LxEmptyState(message: '这个单元的重点句型还在整理中');
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '共 ${items.length} 条，点句子或「听」听正常语速，点「慢读」听慢速；___ 处换成学过的词。',
                    key: const ValueKey<String>('sentences-count'),
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: LxButton.subject(
                      'english',
                      key: const ValueKey<String>('sentences-go-blocks'),
                      label: '去拼一拼 · 句子积木',
                      expand: false,
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              SentenceBlocksPage(assetPath: widget.assetPath),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LxCard(
                        key: ValueKey<String>('sentence-$i'),
                        padding: const EdgeInsets.all(12),
                        child: InkWell(
                          key: ValueKey<String>('sentence-tap-$i'),
                          onTap: () => _speech.speak(items[i]),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                items[i],
                                style: TextStyle(
                                  fontFamily: LxTheme.fontFamily,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  LxButton.primary(
                                    key: ValueKey<String>('sentence-listen-$i'),
                                    label: '听',
                                    expand: false,
                                    onPressed: () => _speech.speak(items[i]),
                                  ),
                                  LxButton.secondary(
                                    key: ValueKey<String>('sentence-slow-$i'),
                                    label: '慢读',
                                    expand: false,
                                    onPressed: () =>
                                        _speech.speakSlow(items[i]),
                                  ),
                                  if (_canPractice(items[i]))
                                    LxButton.secondary(
                                      key: ValueKey<String>(
                                        'sentence-blocks-$i',
                                      ),
                                      label: '拼一拼',
                                      expand: false,
                                      onPressed: () =>
                                          Navigator.of(context).push<void>(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  SentenceBlocksPage(
                                                    assetPath: widget.assetPath,
                                                    pattern: items[i],
                                                  ),
                                            ),
                                          ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
