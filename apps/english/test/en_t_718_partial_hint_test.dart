import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 重玩复验：只玩完第一关（满分）就回课，课上的星是各步最低所以仍 0 颗，
/// 要写明「已完成 k/N 步，全部完成后给星」，不让满分的孩子困惑。
void main() {
  testWidgets('玩了一步未全完：课卡写已完成 k/N 步；一步没玩不写', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore(unitCode: 'Unit 2');
    final p = Progress()..record('lesson-1-word', 3);
    await store.save(p);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit2.json'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    final hint = find.byKey(const ValueKey<String>('lesson-1-partial'));
    await tester.scrollUntilVisible(hint, 200);
    expect(hint, findsOneWidget);
    expect(find.textContaining('全部完成后给星'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('lesson-2-partial')),
      findsNothing,
    );
  });
}
