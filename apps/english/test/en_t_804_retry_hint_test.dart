import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-804：玩过但首答不到 80% 的步骤不给星，课卡写「还需再练」；拿到星后不再显示；已有的星不收回。
void main() {
  test('Progress：tried 往返、needsRetry 随星变化，已有星只升不降', () {
    final p = Progress()..markTried('a');
    expect(p.needsRetry('a'), isTrue);
    p.record('a', 1);
    expect(p.needsRetry('a'), isFalse);
    p.record('a', 0);
    expect(p.stars['a'], 1);
    final q = Progress.fromJson(Progress().toJson()..['tried'] = ['b']);
    expect(q.tried, ['b']);
    expect(Progress.fromJson(Progress().toJson()).tried, isEmpty);
  });

  testWidgets('课卡：玩过没拿到星 → 还需再练；没玩过不写', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore(unitCode: 'Unit 2');
    final p = Progress()..markTried('lesson-1-word');
    await store.save(p);
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit2.json'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('lesson-1-retry'), skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('lesson-2-retry'), skipOffstage: false),
      findsNothing,
    );
  });
}
