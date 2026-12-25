// CH-167：第一单元正式数据已不再讲偏旁（教材本课不教），
// 汉字工坊的测试改用冻结的旧偏旁牌夹具，只验证工坊自身的玩法。
import 'dart:convert';
import 'dart:io';

import 'package:lelexue_chinese/domain/unit_data.dart';

import 'volume_paths.dart';

Map<String, dynamic> workshopUnit1Json() {
  final json = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final fixture = jsonDecode(
    File('test/fixtures/workshop_unit1_radicals.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {...json, ...fixture};
}

ChineseUnitData workshopUnit1() =>
    ChineseUnitData.fromJson(workshopUnit1Json());
