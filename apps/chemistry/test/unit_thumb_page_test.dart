import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// C-IN-40：单元页每个单元有自己的缩略图。
void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('宽 $w：第一单元显示缩略图', (tester) async {
      tester.view.physicalSize = Size(w, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('u-thumb'),
            storage: await unlockedStorage(UserId('u-thumb')),
            subject: SubjectCode.chemistry,
            onExit: () {},
          ),
        ),
      );
      await findInEntry(tester, find.byKey(const Key('chem-unit-1')));
      expect(find.byKey(const Key('chem-unit-1-thumb')), findsOneWidget);
    });
  }
}
