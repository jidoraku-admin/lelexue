import 'package:material_ui/material_ui.dart';

import '../domain/vocab_card.dart';

/// 词汇卡（WBS 7.1）：词、义、例句；点喇叭回调播放读音。
class VocabCardView extends StatelessWidget {
  const VocabCardView({super.key, required this.card, this.onPlayAudio});

  final VocabCard card;
  final void Function(String audioAsset)? onPlayAudio;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('vocab-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    card.en,
                    key: const Key('vc-en'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('vc-audio'),
                  icon: const Icon(Icons.volume_up),
                  onPressed: onPlayAudio == null
                      ? null
                      : () => onPlayAudio!(card.audioAsset),
                ),
              ],
            ),
            Text(card.zh, key: const Key('vc-zh')),
            const SizedBox(height: 8),
            Text(card.example, key: const Key('vc-example')),
          ],
        ),
      ),
    );
  }
}
