import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/phonics_split.dart';

/// 拼读拆分分色显示（EN-T-255 ①）：每个字母组合一种颜色，下方标对应发音；发音另有文字，不靠颜色单独传达。
class PhonicsSplitView extends StatelessWidget {
  const PhonicsSplitView({super.key, required this.parts});

  final List<PhonicsPart> parts;

  static const _colors = [
    LxColors.error,
    Color(0xFF1565C0),
    Color(0xFF2E7D32),
    Color(0xFFEF6C00),
    Color(0xFF6A1B9A),
  ];

  @override
  Widget build(BuildContext context) {
    var i = 0;
    return Padding(
      key: const Key('phonics-split'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        spacing: 6,
        children: [
          for (final p in parts)
            if (p.isSeparator)
              Text(
                p.letters,
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: 22,
                  color: LxColors.text,
                ),
              )
            else
              _cell(p, _colors[i++ % _colors.length]),
        ],
      ),
    );
  }

  Widget _cell(PhonicsPart p, Color color) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        p.letters,
        key: const Key('phonics-letters'),
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
      Text(
        p.sound,
        key: const Key('phonics-sound'),
        style: TextStyle(
          fontFamily: LxTheme.fontFamily,
          fontSize: 14,
          color: color,
        ),
      ),
    ],
  );
}
