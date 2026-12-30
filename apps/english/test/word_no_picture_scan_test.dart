import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_art_index.dart';
import 'package:lelexue_english/ui/word_icon.dart';

void main() {
  test('扫描：词卡里无插画无图标的词都在首字圆标清单内（EN-T-410）', () {
    final dir = Directory('assets/data/pep/cards');
    for (final f in dir.listSync().whereType<File>()) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r'"en":\s*"([^"]+)"').allMatches(text)) {
        final w = m.group(1)!;
        if (wordIllustration(w) == null &&
            wordIcon(w) == null &&
            wordArtAssetFor(w) == null) {
          expect(initialBadgeWords.contains(w.toLowerCase()), isTrue,
              reason: '$w 无图也不在首字圆标清单');
        }
      }
    }
  });
}
