import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C1-08-d：从化学入口进入练习页，向导固定提醒与实验安全提示都显示。
final Map<String, ProgressStorage> _storage = {};

void main() {
  setUpAll(installGuideFixture);
  setUp(() async {
    _storage['u-safety-1'] = await unlockedStorage(UserId('u-safety-1'));
  });

  Future<void> openEntry(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-safety-1'),
          storage: _storage['u-safety-1'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  for (final label in ['实验 · 过氧化氢制氧', '实验 · 木炭、铁丝在氧气中燃烧']) {
    testWidgets('入口进入「$label」：向导提醒与实验安全提示常驻', (tester) async {
      await openEntry(tester);
      await findInEntry(tester, find.text(label));
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('guide-safety')), findsOneWidget);
      expect(find.text('向导提醒：$guideSafetyLine'), findsOneWidget);
      expect(find.byKey(const Key('safety-notice')), findsOneWidget);
    });
  }
}
