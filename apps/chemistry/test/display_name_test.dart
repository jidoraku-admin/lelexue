import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/display_name.dart';

void main() {
  test('去掉内部代号，按课题 → 步骤显示', () {
    expect(displayName('U1 应用 物理变化与化学变化（2★）'), '应用 物理变化与化学变化 2★');
    expect(displayName('U2 迁移 氧气的收集（3★）'), '迁移 氧气的收集 3★');
    expect(displayName('E1 氧气的收集'), '实验 氧气的收集');
    expect(displayName('现象预测 X2-2'), '现象预测');
    expect(displayName('U1 物理变化与化学变化', level: 1), '物理变化与化学变化 1★');
    expect(displayName('U1 仪器配对 仪器与用途'), '仪器配对 仪器与用途');
  });

  test('已带星级的名称不重复追加', () {
    expect(displayName('U1 应用 仪器（2★）', level: 2), '应用 仪器 2★');
  });
}
