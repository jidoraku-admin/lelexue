// MA-91：学页检查题选项洗牌并重映射 answer。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';

void main() {
  test('洗牌保持答案内容不变，且同题结果确定', () {
    final a = shuffleCheckOptions('题干甲', ['对', '错1', '错2', '错3'], 0);
    final b = shuffleCheckOptions('题干甲', ['对', '错1', '错2', '错3'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answer], '对');
    expect(a.options.toSet(), {'对', '错1', '错2', '错3'});
  });

  test('不同题干答案位置分散，越界答案原样返回', () {
    final pos = <int>{
      for (var i = 0; i < 40; i++)
        shuffleCheckOptions('题$i', ['对', 'x', 'y'], 0).answer,
    };
    expect(pos.length, greaterThan(1));
    final r = shuffleCheckOptions('s', ['a', 'b'], 5);
    expect(r.options, ['a', 'b']);
    expect(r.answer, 5);
  });
}
