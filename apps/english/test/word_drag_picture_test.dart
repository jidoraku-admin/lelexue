import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:lelexue_english/ui/word_icon.dart';

/// EN-T-392 重开：没有专门图标的词（can）不能配上无关的爱心。
void main() {
  test('can 无专门图标，不配图', () {
    expect(wordDragHasPicture('can'), isFalse);
  });
  test('arm 无专门图标，不配通用图标（批次 3 重玩）', () {
    expect(wordDragHasPicture('arm'), isFalse);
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
