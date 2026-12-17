import 'dart:io';

import 'package:lelexue_chemistry/content/chemistry_guide.dart';

/// 测试用：把现册向导台词数据读入当前上下文（入口启动时由 loadGuides 完成）。
void useRealGuides() {
  ChemistryGuides.current = parseGuides(
    File('assets/rj/g9a/data/guides.json').readAsStringSync(),
  );
}
