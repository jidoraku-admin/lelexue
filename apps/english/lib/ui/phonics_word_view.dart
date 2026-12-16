import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../domain/phonics.dart';

const phonicsAssetU1 = 'assets/data/phonics_u1.json';

const _palette = <Color>[
  Color(0xFFD32F2F),
  Color(0xFF1976D2),
  Color(0xFF388E3C),
  Color(0xFFF57C00),
  Color(0xFF7B1FA2),
];

/// 分色显示拼读拆分：每个字母组合一种颜色，下方标对应发音；不发音的字母灰色。
/// 词表里没有的词退回普通文字显示。
class PhonicsWordView extends StatelessWidget {
  const PhonicsWordView({super.key, required this.word, required this.table});

  final String word;
  final PhonicsTable? table;

  @override
  Widget build(BuildContext context) {
    final words = table?.split(word);
    final big = Theme.of(context).textTheme.headlineMedium;
    if (words == null) {
      return Text(word, textAlign: TextAlign.center, style: big);
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [for (final w in words) _one(w, big)],
    );
  }

  Widget _one(List<PhonicsPart> parts, TextStyle? big) {
    var color = 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in parts)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              children: [
                Text(
                  p.letters,
                  key: const Key('phonics-letters'),
                  style: big?.copyWith(
                    color: p.silent ? Colors.grey : _palette[color++ % 5],
                  ),
                ),
                Text(
                  p.silent ? '·' : '/${p.sound}/',
                  key: const Key('phonics-sound'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<PhonicsTable> loadPhonicsTable([String path = phonicsAssetU1]) async =>
    PhonicsTable.fromJson(await rootBundle.loadString(path));
