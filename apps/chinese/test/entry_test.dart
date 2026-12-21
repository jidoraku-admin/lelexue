import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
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
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () => exited++,
          loader: () => Completer<ChineseUnitData>().future,
        ),
      ),
    );
    expect(find.textContaining('乐乐学·语文'), findsOneWidget);
    expect(tester.widget<ChineseEntry>(find.byType(ChineseEntry)).userId, uid);
    await tester.tap(find.byKey(const Key('lesson-close')));
    expect(exited, 1);
  });
}
