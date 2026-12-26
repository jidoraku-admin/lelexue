import '../data/english_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/phonics_split.dart';
import '../domain/vocab_card.dart';
import 'phonics_split_view.dart';

/// 词汇卡（WBS 7.1）：自制插画、词、义、例句；喇叭播放正常音，乌龟播放慢速音（EN-T-253）。
class VocabCardView extends StatelessWidget {
  const VocabCardView({
    super.key,
    required this.card,
    this.onPlayAudio,
    this.onPlaySlow,
  });

  final VocabCard card;
  final void Function(String audioAsset)? onPlayAudio;
  final void Function(String slowAudioAsset)? onPlaySlow;

  @override
  Widget build(BuildContext context) {
    return LxCard(
      padding: EdgeInsets.zero,
      key: const Key('vocab-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Semantics(
                label: card.en,
                child: SvgPicture.asset(bundle: englishBundle, 
                  card.imageAsset,
                  key: const Key('vc-image'),
                  width: 120,
                  height: 120,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    card.en,
                    key: const Key('vc-en'),
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                LxIconButton(
                  key: const Key('vc-audio'),
                  tooltip: '朗读',
                  icon: Icons.volume_up,
                  onPressed: onPlayAudio == null
                      ? null
                      : () => onPlayAudio!(card.audioAsset),
                ),
                LxIconButton(
                  key: const Key('vc-audio-slow'),
                  tooltip: '慢速',
                  icon: Icons.slow_motion_video,
                  onPressed: onPlaySlow == null
                      ? null
                      : () => onPlaySlow!(card.slowAudioAsset),
                ),
              ],
            ),
            if (phonicsFor(card.en) != null)
              PhonicsSplitView(parts: phonicsFor(card.en)!),
            Text(card.zh, key: const Key('vc-zh')),
            const SizedBox(height: 8),
            Text(card.example, key: const Key('vc-example')),
          ],
        ),
      ),
    );
  }
}
