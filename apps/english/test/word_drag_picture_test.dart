import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';

/// EN-T-392 重开：没有专门图标的词（can）不能配上无关的爱心。
void main() {
  test('can 无专门图标，不配图', () {
    expect(wordDragHasPicture('can'), isFalse);
  });
  test('arm 无专门图标，不配通用图标（批次 3 重玩）', () {
    expect(wordDragHasPicture('arm'), isFalse);
  });
  test('pencil 有专门图标', () {
    expect(wordDragHasPicture('pencil'), isTrue);
  });
}
