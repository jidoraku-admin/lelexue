import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/word_art_index.dart';
import 'package:lelexue_english/ui/shop_page.dart';

// EN-T-548：商店交易只卖店里真能买到的东西，顾客点单才成情景。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('宠物店、水果店有商品；U1、U2、U6 没有商品（不出商店交易）', () async {
    expect(await sellableGoods('unit3'), containsAll(['cat', 'fish', 'dog']));
    expect(await sellableGoods('unit4'), containsAll(['apple', 'banana']));
    // 家人、身体部位、数字和动作不是商品。
    for (final u in ['unit1', 'unit2', 'unit6']) {
      expect(await sellableGoods(u), isEmpty, reason: u);
    }
    // 不会把 small、big、tall、Miss、school、sun 之类卖出去。
    final all = {
      ...await sellableGoods('unit3'),
      ...await sellableGoods('unit4'),
      ...await sellableGoods('unit5'),
    };
    for (final bad in [
      'small',
      'big',
      'tall',
      'miss',
      'school',
      'sun',
      'water',
      'draw',
      'sea',
      'eat',
      'four',
    ]) {
      expect(all.contains(bad), isFalse, reason: bad);
    }
  });

  test('EN-T-552：U4 水果店至少 3 样商品有插画（banana、grape、orange 也配图）', () async {
    final g = await sellableGoods('unit4');
    expect(
      g.where((e) => wordArtAssetFor(e) != null).length,
      greaterThanOrEqualTo(3),
    );
  });
}
