// MA-46-e：错题回收小关——错题筛选与课页入口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/wrong_book.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:material_ui/material_ui.dart';

String _src() =>
    File('assets/data/math-g3-unit01-items.json').readAsStringSync();

void main() {
  final lesson = lessonsOfUnit(1).first;

  test('recycleSource 只留仍答错的题，最多 3 道；无命中返回 null', () {
    final items = parseUnit01Items(_src());
    final ids = items.take(5).map((i) => i.id).toSet();
    final out = parseUnit01Items(recycleSource(_src(), ids)!);
    expect(out.length, lessThanOrEqualTo(3));
    expect(out.every((i) => ids.contains(i.id)), isTrue);
    expect(recycleSource(_src(), {'none'}), isNull);
    expect(recycleSource('not json', ids), isNull);
  });

  Future<void> pump(
    WidgetTester t,
    Map<String, Set<String>> wrong,
    void Function(String) onOpen,
  ) async {
    final catalog = await t.runAsync(
      () => LessonCatalog.load(
        1,
        (u, k) async => k == LessonStepKind.observe ? _src() : null,
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: LessonStepsPage(
          lesson: lesson,
          catalog: catalog!,
          openStep: (_, _, _) {},
          wrongIds: () => wrong,
          openRecycle: (_, s) => onOpen(s),
        ),
      ),
    );
  }

  testWidgets('本课有错题才显示回收入口，点开交出只含错题的数据', (t) async {
    final id = parseUnit01Items(_src())
        .firstWhere((i) => lesson.kpIds.contains(i.id))
        .id;
    String? got;
    await pump(t, {
      learnLessonId(lesson): {id},
    }, (s) => got = s);
    expect(find.byKey(const Key('lesson-step-recycle')), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-step-recycle')));
    expect(parseUnit01Items(got!).every((i) => i.id == id), isTrue);
  });

  testWidgets('没有错题不显示回收入口', (t) async {
    await pump(t, {}, (_) {});
    expect(find.byKey(const Key('lesson-step-recycle')), findsNothing);
  });
}
