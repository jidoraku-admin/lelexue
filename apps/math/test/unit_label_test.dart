import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

void main() {
  test('单元标签支持任意单元数', () {
    expect(mathUnitLabel(1), '第一单元');
    expect(mathUnitLabel(9), '第九单元');
    expect(mathUnitLabel(10), '第十单元');
    expect(mathUnitLabel(12), '第十二单元');
    expect(mathUnitLabel(20), '第二十单元');
    expect(mathUnitLabel(21), '第二十一单元');
  });
}
