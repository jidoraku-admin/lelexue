import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/speech_player.dart';
import '../domain/learn_content.dart';
import '../domain/read_along.dart';
import 'read_along_page.dart';
import 'sentence_card_view.dart';
import 'vocab_card_view.dart';

/// 新学讲解页（WBS 7.1～7.3，EN-T-208）：词汇卡、句型讲解卡、语法小讲解。
class LearnCardsPage extends StatefulWidget {
  const LearnCardsPage({
    super.key,
    required this.content,
    this.recorder = const UnavailableRecorder(),
    this.onComplete,
  });

  /// 学习关入口：点底部「完成」时回调（课页用来记录该课已学）。为 null 时不显示按钮。
  final Future<void> Function()? onComplete;

  final LearnContent content;
  final Recorder recorder;

  @override
  State<LearnCardsPage> createState() => _LearnCardsPageState();
}

class _LearnCardsPageState extends State<LearnCardsPage> {
  final SpeechPlayer _speech = SpeechPlayer();

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.content;
    final h = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: const Text('讲解卡'),
        actions: [englishReportButton(gameId: 'learn_cards')],
      ),
      body: ListView(
        key: const Key('learn-cards-list'),
        padding: const EdgeInsets.all(16),
        children: [
          Text('词汇卡', style: h),
          Align(
            alignment: Alignment.centerLeft,
            child: LxButton.secondary(
              key: const Key('read-along-entry'),
              expand: false,
              label: '跟读练习',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReadAlongPage(
                    words: [for (final v in c.vocab) v.en],
                    recorder: widget.recorder,
                    meanings: {for (final v in c.vocab) v.en: v.zh},
                  ),
                ),
              ),
            ),
          ),
          for (final v in c.vocab)
            VocabCardView(
              card: v,
              onPlayAudio: (_) => _speech.speak(v.en),
              onPlaySlow: (_) => _speech.speakSlow(v.en),
            ),
          const SizedBox(height: 12),
          Text('句型讲解', style: h),
          for (final s in c.sentences) SentenceCardView(card: s),
          const SizedBox(height: 12),
          Text('语法小讲解', style: h),
          for (final g in c.grammar)
            LxCard(
              key: Key('grammar-${g.id}'),
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(g.point),
                subtitle: Text(g.explanation),
              ),
            ),
          if (widget.onComplete != null) ...[
            const SizedBox(height: 16),
            LxButton.primary(
              key: const Key('learn-complete'),
              label: '学完了，去练习',
              onPressed: () async {
                await widget.onComplete!();
                if (context.mounted) Navigator.of(context).pop(true);
              },
            ),
          ],
        ],
      ),
    );
  }
}
