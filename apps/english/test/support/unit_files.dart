import 'dart:io';

import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// 读取 assets/data/ 下指定文件中的单元（flutter test 在 apps/english 目录下运行）。
Unit loadUnitFile(String file) =>
    const UnitLoader().parse(File('assets/data/$file').readAsStringSync());
