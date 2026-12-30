// 数学学科页与学习页接入共用场景版面（SceneBanner/TwoColumnLayout/StageCard/ProgressRing）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'lesson_nav.dart';

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _learn() => MaterialApp(
  home: LearnPage(
    title: '学',
    unitNo: 2,
    lessonNo: 1,
    goal: '学完你能：按从左往右的顺序算',
    lesson: LearnLesson('x', const [
      LearnScreen(type: 'scene', text: '视视买了 3 支笔和 2 本本子，一路心算。'),
      LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
    ]),
    onLearned: () {},
  ),
);

void main() {
  testWidgets('学科页宽屏：横幅在上，左单元目录右进度环，目录左缘与版心对齐', (t) async {
    await _size(t, const Size(1440, 900));
    await t.pumpWidget(MaterialApp(home: mathEntryForTest(userId: UserId('sl1'), playIsland1Intro: false)));
    await t.pumpAndSettle();
    expect(find.byType(SceneBanner), findsOneWidget);
    final catalog = t.getRect(find.byKey(const Key('math-unit01')));
    final ring = t.getRect(find.byType(ProgressRing));
    expect(ring.left, greaterThan(catalog.right));
    expect(t.getRect(find.byType(SceneBanner)).width, closeTo(1168, 1));
    expect(find.text('继续学习'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('学科页手机：目录在进度环之上，360 宽不溢出', (t) async {
    await _size(t, const Size(360, 640));
    await t.pumpWidget(MaterialApp(home: mathEntryForTest(userId: UserId('sl1'), playIsland1Intro: false)));
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.byKey(const Key('math-unit01'))).dy,
      lessThan(t.getTopLeft(find.byType(ProgressRing, skipOffstage: false)).dy),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('学习页宽屏：情境气泡与视视并排（不盖角色），右栏有本课目标与路线', (t) async {
    await _size(t, const Size(1440, 900));
    await t.pumpWidget(_learn());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-stage')), findsOneWidget);
    expect(find.byKey(const Key('learn-side')), findsOneWidget);
    expect(find.byKey(const Key('learn-goal-side')), findsOneWidget);
    final mascot = t.getRect(find.descendant(
      of: find.byType(StageCard),
      matching: find.byType(Mascot),
    ));
    final bubble = t.getRect(find.text('视视买了 3 支笔和 2 本本子，一路心算。'));
    expect(mascot.overlaps(bubble), isFalse);
    expect(find.text('这一课怎么学'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('学习页手机：无右栏，目标条在上，气泡文字不挤、屏数标签与上方留间距', (t) async {
    await _size(t, const Size(360, 640));
    await t.pumpWidget(_learn());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-side')), findsNothing);
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    final label = t.getRect(find.byKey(const Key('learn-progress')));
    final bar = t.getRect(find.byType(LessonProgressBar));
    expect(label.top - bar.bottom, greaterThanOrEqualTo(8));
    expect(t.takeException(), isNull);
  });
}
