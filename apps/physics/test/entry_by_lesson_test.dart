import 'package:flutter_test/flutter_test.dart';
import 'catalog_helper.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// PH-IN-10：入口为 单元 → 课 → 该课掌握步骤。
Widget _app() => MaterialApp(
  home: buildSubjectEntry(
    userId: UserId('by-lesson-physics'),
    subject: SubjectCode.physics,
    onExit: () {},
    storage: InMemoryProgressStorage(),
    unlockAll: true,
  ),
);

void main() {
  test('课表与设计一致：各章课数', () async {
    final cat = await loadTestCatalog();
    final counts = <int, int>{
      for (var ch = 1; ch <= cat.unitCount; ch++) ch: cat.lessonCount(ch),
    };
    expect(counts, {1: 4, 2: 5, 3: 5, 4: 5, 5: 5, 6: 4});
  });

  testWidgets('每章每课都有课标题；第一章 P1 在第 1 课下', (t) async {
    t.view.physicalSize = const Size(800, 30000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final p1 = find.byKey(const Key('entry-slice-p1'));
    final l1 = find.byKey(const Key('lesson-1-1'));
    final l2 = find.byKey(const Key('lesson-1-2'));
    expect(l1, findsOneWidget);
    final y1 = t.getTopLeft(l1).dy;
    final yp = t.getTopLeft(p1).dy;
    final y2 = t.getTopLeft(l2).dy;
    expect(yp > y1 && yp < y2, isTrue);
    final cat = await loadTestCatalog();
    for (var ch = 1; ch <= cat.unitCount; ch++) {
      for (var l = 1; l <= cat.lessonCount(ch); l++) {
        final k = find.byKey(Key('lesson-$ch-$l'));
        expect(k, findsOneWidget);
        expect(find.text(cat.lessonTitle(ch, l)), findsOneWidget);
      }
    }
  });
}
