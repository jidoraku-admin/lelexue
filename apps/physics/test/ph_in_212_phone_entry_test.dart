import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/ch01_fixture.dart';

// PH-IN-212：手机 360 宽入口行不再被省略号截断；闯关页页头高亮「闯」。
const _rawSim =
    '{"source":"t","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[{"type":"sim","simId":"ch01_ruler","text":"先猜"},{"type":"keypoints","keyPoints":["甲","乙","丙"]}]}]}';

Widget _app({Map<String, LearnLesson> learn = const {}}) => MaterialApp(
  home: buildSubjectEntry(
    expandPractice: true,
    userId: UserId('phone-entry'),
    subject: SubjectCode.physics,
    onExit: () {},
    storage: InMemoryProgressStorage(),
    unlockAll: true,
    learnTexts: Future.value(
      parseLearnTexts(File('assets/pep/g8a/learn/ui.json').readAsStringSync()),
    ),
    learnData: Future.value(learn),
  ),
);

void main() {
  testWidgets('360 宽：练习入口行的文字不设行数上限、不用省略号', (t) async {
    t.view.physicalSize = const Size(360, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final rows = find.byWidgetPredicate(
      (w) => w is InkWell && '${w.key}'.contains('entry-'),
    );
    expect(rows, findsWidgets);
    for (final r in rows.evaluate()) {
      final text = find
          .descendant(of: find.byWidget(r.widget), matching: find.byType(Text))
          .evaluate()
          .map((e) => e.widget as Text)
          .first;
      expect(text.maxLines, isNull, reason: '${r.widget.key}');
      expect(text.overflow, isNot(TextOverflow.ellipsis));
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('闯关页（P3）页头高亮「闯」', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    expect(find.textContaining('闯'), findsOneWidget);
  });

  testWidgets('「动手试一试」页有中文标题、返回按钮，不再是英文 Back 的裸页面', (t) async {
    t.view.physicalSize = const Size(360, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _app(learn: {for (final l in parseLearnChapter(_rawSim)) l.lessonId: l}),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('entry-learn-1-1')));
    t.view.physicalSize = const Size(360, 800);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-open-sim')));
    await t.pumpAndSettle();
    expect(find.textContaining('动手试一试'), findsWidgets);
    expect(find.byKey(const Key('try-sim-done')), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    await t.tap(find.byKey(const Key('try-sim-done')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('try-sim-done')), findsNothing);
    expect(find.byKey(const Key('learn-open-sim')), findsOneWidget);
  });
}
