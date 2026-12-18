import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_acceptance.dart';
import 'package:lelexue_english/ui/acceptance_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

void main() {
  testWidgets('验收开始页显示今天剩余挑战次数（12.5）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 13, 12);
    final progress = Progress()
      ..recordAcceptance(now.subtract(const Duration(hours: 3)));
    await tester.pumpWidget(
      MaterialApp(
        home: AcceptancePage(
          unit: loadUnitFile('pep/unit1.json'),
          bank: loadAcceptanceBank('pep/unit1.json'),
          progress: progress,
          store: const ProgressStore(unitCode: 'Unit 1'),
          clock: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final left = acceptanceDailyLimit - 1;
    expect(
      find.text('今天还可以挑战 $left 次（每天最多 $acceptanceDailyLimit 次）'),
      findsOneWidget,
    );
  });
}
