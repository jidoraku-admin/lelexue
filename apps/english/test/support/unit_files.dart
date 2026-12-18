import 'dart:io';

import 'package:lelexue_english/data/acceptance_bank.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// 读取 assets/data/ 下指定文件中的单元（flutter test 在 apps/english 目录下运行）。
Unit loadUnitFile(String file) =>
    const UnitLoader().parse(File('assets/data/$file').readAsStringSync());

/// 读取指定单元文件对应的验收卷题库（同目录 question_bank/<单元>_choose.json）。
List<Question> loadAcceptanceBank(String unitFile) {
  final slash = unitFile.lastIndexOf('/');
  final dir = slash < 0 ? '' : unitFile.substring(0, slash + 1);
  final name = unitFile.substring(slash + 1).replaceAll('.json', '');
  return parseAcceptanceBank(
    File('assets/data/${dir}question_bank/${name}_choose.json')
        .readAsStringSync(),
  );
}
