// MA-72：学页天平与称象演示是真操作（每点一次换下一件物品／下一步）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/scale_demo.dart';

void main() {
  test('天平物品：2 袋盐正好 1000 克', () {
    expect(scaleDemoCaption(3), contains('1000 克，就是 1 千克'));
    expect(scaleDemoCaption(5), scaleDemoCaption(0));
  });
  test('称象三步循环', () {
    expect(weighDemoCaption(0), contains('水位线'));
    expect(weighDemoCaption(2), contains('等于大象的重量'));
    expect(weighDemoCaption(3), weighDemoCaption(0));
  });
}
