import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_unit1_adapter.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/growth_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

// CH-IN-1：成长面板从入口可达。
void main() {
  Map<String, dynamic> load(String n) =>
      jsonDecode(File('mastery-rules/$n').readAsStringSync())
          as Map<String, dynamic>;

  testWidgets('入口页显示成长面板', (t) async {
    final data = ChineseUnitData.fromJson(
        jsonDecode(File('assets/data/chinese-unit1.json').readAsStringSync())
            as Map<String, dynamic>);
    await t.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('u-growth'),
        subject: SubjectCode.chinese,
        onExit: () {},
        loader: () async => data,
        masteryLoader: () async => ChineseMastery.fromJson(
            load('chinese.json'), load('chinese-xp.json')),
        totalXp: 130,
        stars: const {'偏旁': 2},
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byType(GrowthPanel), findsOneWidget);
    expect(find.text('偏旁  ★★☆'), findsOneWidget);
  });
}
