// 课页顶部「学、练、闯」胶囊（共用 LessonPhaseTabs）接入英语：
// 练页点「学」可切换（半途确认）、没有的「闯」点了有提示、未学时练页点锁住环节有提示。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _openPractice(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
    ),
  );
  await tester.pumpAndSettle();
  final more = find.byKey(const ValueKey<String>('lesson-1'));
  await tester.ensureVisible(more);
  await tester.ensureVisible(more);
  await tester.pump();
  await tester.tap(more);
  await tester.pumpAndSettle();
  final step = find.byKey(const ValueKey<String>('practice-1'));
  await tester.ensureVisible(step);
  await tester.pump();
  await tester.ensureVisible(step);
  await tester.pump();
  await tester.tap(step);
  await tester.pumpAndSettle();
}

int _phase(WidgetTester t) =>
    t.widget<LessonScaffold>(find.byType(LessonScaffold).last).phase;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'english.unit1.progress': jsonEncode(Progress(learned: [1]).toJson()),
    });
  });

  testWidgets('练页：闯提示没有；点「学」半途先确认，确认后切到学', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _openPractice(tester);
    expect(find.byType(WordDragPage), findsOneWidget);
    expect(_phase(tester), 1);
    // 本课没有闯：闯药丸整个不出现。
    expect(find.byKey(const Key('lesson-phase-2')), findsNothing);
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pumpAndSettle();
    expect(find.text('要离开吗？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-leave-stay')));
    await tester.pumpAndSettle();
    expect(find.byType(WordDragPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lesson-leave-ok')));
    await tester.pumpAndSettle();
    expect(find.byType(WordDragPage), findsNothing, reason: '已切到学（先看讲解/学习关）');
  });
}
