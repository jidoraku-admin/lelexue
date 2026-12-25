/// 入口按钮的显示名：去掉内部代号（U1、E1、X2-2 等），按「课题 → 步骤」展示。
/// 例：「U1 应用 物理变化与化学变化（2★）」→「应用 物理变化与化学变化 2★」；
/// 「E1 氧气的收集」→「实验 氧气的收集」；「现象预测 X2-2」→「现象预测」。
String displayName(String raw, {int? level}) {
  var s = raw.trim();
  s = s.replaceFirstMapped(RegExp(r'^E\d+\s+'), (_) => '实验 ');
  s = s.replaceFirst(RegExp(r'^[UXS]\d+(-\d+)?\s+'), '');
  s = s.replaceAll(RegExp(r'\s+[UXE]\d+(-\d+)?(?=\s|$)'), '');
  s = s.replaceAllMapped(RegExp(r'（(\d)★）'), (m) => ' ${m[1]}★');
  if (level != null && !s.contains('★')) s = '$s $level★';
  return s.trim();
}
