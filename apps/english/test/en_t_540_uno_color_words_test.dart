import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/game_item.dart';
import 'package:lelexue_english/domain/word_uno.dart';

GameItem _i(String en, String zh) =>
    GameItem(id: en, text: en, label: zh, detail: '');

void main() {
  test('EN-T-540 单词 UNO：色彩词不会涂成别的颜色，没有同名花色的色彩词不进牌堆', () {
    final g = WordUno.fromItems([
      _i('red', '红色'),
      _i('yellow', '黄色'),
      _i('blue', '蓝色'),
      _i('green', '绿色'),
      _i('orange', '橙色'),
      _i('pink', '粉色'),
    ], seed: 1);
    final all = [...g.hand, ...g.drawPile, g.top];
    expect(all.where((c) => c.text == 'yellow' || c.text == '黄色'), isEmpty);
    expect(all.where((c) => c.text == 'pink' || c.text == '粉色'), isEmpty);
    const suit = {'blue': 1, 'green': 2, 'orange': 3, 'red': 0};
    const zh = {'蓝色': 1, '绿色': 2, '橙色': 3, '红色': 0};
    for (final c in all.where((c) => !c.isWild)) {
      expect(c.color, c.isEnglish ? suit[c.text] : zh[c.text], reason: c.text);
    }
  });
}
