import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:lelexue_english/ui/word_icon.dart';

/// EN-T-392 重开、EN-T-410：can、arm、help 都配对应图标，没有配无关的图。
void main() {
  test('can、arm、help 有对应图标（EN-T-410）', () {
    for (final w in ['can', 'arm', 'help']) {
      expect(wordDragHasPicture(w), isTrue, reason: w);
    }
  });
  test('图标与词义不符的词不配专门图标（逐词核对）', () {
    for (final w in [
      'tomato', 'banana', 'orange', 'grape', 'lemon', 'candy',
      'juice', 'cola', 'chicken', 'sharpener', 'mouth', 'potato',
    ]) {
      expect(hasDedicatedIcon(w), isFalse, reason: w);
    }
  });
  test('pencil 有专门图标', () {
    expect(wordDragHasPicture('pencil'), isTrue);
  });
}
