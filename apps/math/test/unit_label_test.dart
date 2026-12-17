// MA-49-a A2：单元叫法不限 9 个单元。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('mathUnitLabel 支持 1～99', () {
    expect(mathUnitLabel(1), '第一单元');
    expect(mathUnitLabel(9), '第九单元');
    expect(mathUnitLabel(10), '第十单元');
    expect(mathUnitLabel(11), '第十一单元');
    expect(mathUnitLabel(20), '第二十单元');
    expect(mathUnitLabel(23), '第二十三单元');
    expect(mathUnitLabel(0), '第 0 单元');
    expect(mathUnitLabel(100), '第 100 单元');
  });
}
