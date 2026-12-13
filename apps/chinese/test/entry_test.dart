import 'dart:async';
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

// CH-17-b：hub 调用 buildSubjectEntry，语文入口接收 UserId 并可返回。
void main() {
  testWidgets('入口接收 UserId 并保存，返回按钮调用 onExit', (tester) async {
    var exited = 0;
    final uid = UserId('u-entry-1');
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () => exited++,
          loader: () => Completer<ChineseUnitData>().future,
        ),
      ),
    );
    expect(find.text('乐乐学·语文'), findsOneWidget);
    expect(tester.widget<ChineseEntry>(find.byType(ChineseEntry)).userId, uid);
    await tester.tap(find.byIcon(Icons.arrow_back));
    expect(exited, 1);
  });

  // CH-IN-1：成长面板从入口可达。
  testWidgets('入口页显示成长面板', (tester) async {
    Map<String, dynamic> load(String n) =>
        jsonDecode(File('mastery-rules/$n').readAsStringSync())
            as Map<String, dynamic>;
    final m =
        ChineseMastery.fromJson(load('chinese.json'), load('chinese-xp.json'));
    final data = ChineseUnitData.fromJson(
        jsonDecode(File('assets/data/chinese-unit1.json').readAsStringSync())
            as Map<String, dynamic>);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-entry-2'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () async => data,
          masteryLoader: () async => m,
          totalXp: 130,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GrowthPanel), findsOneWidget);
    expect(find.text('距下一级还差 120 经验'), findsOneWidget);
  });
}
