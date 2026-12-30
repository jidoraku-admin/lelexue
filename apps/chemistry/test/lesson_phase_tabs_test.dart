// 课页顶部「学、练、闯」胶囊（共用 LessonPhaseTabs）接入化学：
// 未学时学页里点锁住的练/闯有提示；学完后练页点「学」可切换（半途确认）；闯关页高亮闯。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/unlocked_storage.dart';

const _unit1 = {
  'source': '测试数据',
  'authored_by': 'human',
  'lessons': [
    {
      'lessonId': 'chemistry.g9.v1.u01.l1',
      'screens': [
        {'type': 'phenomenon', 'text': '蜡烛为什么会变短？'},
        {'type': 'card', 'text': '有新物质生成的变化是化学变化。'},
        {
          'type': 'keypoints',
          'text': '',
          'keyPoints': ['物理变化没有新物质', '化学变化有新物质'],
        },
      ],
    },
  ],
};

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/rj/g9a/learn/unit01.json') {
      throw FlutterError('missing $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(_unit1))));
  }
}

int _phase(WidgetTester t) =>
    t.widget<LessonScaffold>(find.byType(LessonScaffold).last).phase;

Future<void> _pumpEntry(WidgetTester tester, String user) async {
  tester.view.physicalSize = const Size(800, 9000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        userId: UserId(user),
        subject: SubjectCode.chemistry,
        onExit: () {},
        learnBundle: _Bundle(),
      ),
    ),
  );
}

void main() {
  testWidgets('未学：学页里点锁住的「练」「闯」出现还差什么的提示', (tester) async {
    await _pumpEntry(tester, 'u-tabs-1');
    final learn = find.byKey(const Key('chem-lesson-u01.l1-learn'));
    await findInEntry(tester, learn);
    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(_phase(tester), 0);
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pump();
    expect(find.text('先学一学这一课，练习就开了'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.byKey(const Key('lesson-phase-hint')), findsOneWidget);
  });

  testWidgets('闯关页（实验配方）高亮「闯」，点「练」可切换', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final r = recipeIn(
      parseRecipes(File('assets/rj/g9a/data/recipes.json').readAsStringSync()),
      'u02.l1',
    )!;
    final opened = <LessonLampSlot>[];
    final nav = LessonPhaseNav(
      states: () => judgeLessonLamps(
        const LessonLampFacts(learned: true, practiced: true, dared: false),
      ),
      open: opened.add,
    );
    LessonPhaseNav.install(nav);
    addTearDown(() => LessonPhaseNav.remove(nav));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(
                builder: (_) => RecipePage(
                  recipe: r,
                  progress: ChallengeProgress(
                    storage: InMemoryProgressStorage(),
                    userId: UserId('u-tabs-2'),
                  ),
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(_phase(tester), 2);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pumpAndSettle();
    // 还没作答：直接切换，或先确认后切换，最终都回到课页并打开「练」。
    if (find.text('要离开吗？').evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('lesson-leave-ok')));
      await tester.pumpAndSettle();
    }
    expect(opened, [LessonLampSlot.practice]);
  });
}
