import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_art_index.dart';
import 'package:lelexue_english/ui/word_icon.dart';

void main() {
  test('插画索引与 assets/art/pep/words 目录一致', () {
    final onDisk = {
      for (final f in Directory('assets/art/pep/words').listSync())
        if (f.path.endsWith('.svg'))
          f.uri.pathSegments.last.replaceAll('.svg', ''),
    };
    expect(wordArtSlugs, onDisk);
  });

  test('arm 与 hand 用各自的插画，不再共用手掌图标', () {
    expect(wordArtOrIllustration('arm'), 'assets/art/pep/words/arm.svg');
    expect(wordArtOrIllustration('hand'), 'assets/art/pep/words/hand.svg');
    expect(wordArtOrIllustration('arm'), isNot(wordArtOrIllustration('hand')));
    expect(wordIcon('arm'), isNot(wordIcon('hand')));
    expect(
      wordArtOrIllustration('thank you'),
      'assets/art/pep/words/thank_you.svg',
    );
  });
}
