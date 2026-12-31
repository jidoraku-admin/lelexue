import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart' show LessonLampRow;
import 'package:shared/progress/progress_store.dart';

// PH-IN-15：先学后练框架（学习关播放、门槛、知识卡册、答错重放）。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[
 {"type":"phenomenon","text":"现象"},
 {"type":"card","text":"规律","formula":"v = s / t"},
 {"type":"check","check":{"stem":"题","options":["错","对"],"answer":1,"replayScreen":1}},
 {"type":"keypoints","keyPoints":["要点甲","要点乙","要点丙"]}]}]}
''';

LearnTexts _texts() =>
    parseLearnTexts(File('assets/pep/g8a/learn/ui.json').readAsStringSync());

Widget _app({required bool unlockAll}) => MaterialApp(
  home: buildSubjectEntry(
    expandPractice: true,
    userId: UserId('learn-first'),
    subject: SubjectCode.physics,
    onExit: () {},
    storage: InMemoryProgressStorage(),
    unlockAll: unlockAll,
    learnTexts: Future.value(_texts()),
    learnData: Future.value({
      for (final l in parseLearnChapter(_raw)) l.lessonId: l,
    }),
  ),
);

List<bool> _lights(WidgetTester t) {
  final row = t.widget<LessonLampRow>(
    find.descendant(
      of: find.byKey(const Key('lesson-1-1')),
      matching: find.byType(LessonLampRow),
    ),
  );
  return [row.learned, row.practiced, row.challenged];
}

void main() {
  testWidgets('单元地图课站点「学、练、闯」三盏灯随进度点亮（PH-IN-18）', (t) async {
    t.view.physicalSize = const Size(800, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(unlockAll: false));
    await t.pumpAndSettle();
    expect(_lights(t), [false, false, false]);
    await t.tap(find.byKey(const Key('entry-learn-1-1')));
    t.view.physicalSize = const Size(800, 900);
    await t.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('对')); // 选项按题干种子洗牌（PH-IN-62），按文字点
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lesson-close')));
    t.view.physicalSize = const Size(800, 6000);
    await t.pumpAndSettle();
    expect(_lights(t), [true, false, false]);
  });

  testWidgets('「继续学习」无进度先进「学」，学完再到「练」（PH-IN-101）', (t) async {
    t.view.physicalSize = const Size(800, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(unlockAll: false));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('physics-continue')));
    t.view.physicalSize = const Size(800, 900);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-next')), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('对'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lesson-close')));
    t.view.physicalSize = const Size(800, 6000);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('physics-continue')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-next')), findsNothing);
  });

  testWidgets('sim 屏有「动手试一试」并打开模拟页', (t) async {
    const raw =
        '{"source":"t","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[{"type":"sim","simId":"x","text":"先猜"},{"type":"keypoints","keyPoints":["甲","乙","丙"]}]}]}';
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          title: '课',
          lesson: parseLearnChapter(raw).single,
          simBuilder: (id) => Scaffold(body: Text('模拟$id')),
          texts: _texts(),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('learn-open-sim')));
    await t.pumpAndSettle();
    expect(find.text('模拟x'), findsOneWidget);
  });

  test('解析学习数据；格式错误抛 FormatException', () {
    final l = parseLearnChapter(_raw).single;
    expect(l.screens.length, 4);
    expect(l.keyPoints.length, 3);
    expect(() => parseLearnChapter('{'), throwsFormatException);
  });

  testWidgets('首次先学后练：未学练习置灰；学完开放；答错重放对应屏', (t) async {
    t.view.physicalSize = const Size(800, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(unlockAll: false));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('entry-learn-1-1')), findsOneWidget);
    InkWell p1() => t.widget<InkWell>(find.byKey(const Key('entry-slice-p1')));
    expect(p1().onTap, isNull);
    expect(find.textContaining('（先学）'), findsWidgets);

    await t.tap(find.byKey(const Key('entry-learn-1-1')));
    t.view.physicalSize = const Size(800, 900);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    // 答错：重放第 2 屏（规律卡），无失败画面。
    await t.tap(find.text('错'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-formula')), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.text('对'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-card-earned')), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-close')));
    t.view.physicalSize = const Size(800, 6000);
    await t.pumpAndSettle();
    expect(p1().onTap, isNotNull);
    await t.tap(find.byKey(const Key('entry-album')));
    await t.pumpAndSettle();
    expect(find.text('• 要点甲'), findsOneWidget);
  });

  testWidgets('LELEXUE_UNLOCK_ALL 不拦练习，课页第一项仍是学', (t) async {
    t.view.physicalSize = const Size(800, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    final learn = find.byKey(const Key('entry-learn-1-1'));
    final p1 = find.byKey(const Key('entry-slice-p1'));
    expect(learn, findsOneWidget);
    expect(t.widget<InkWell>(p1).onTap, isNotNull);
    expect(t.getTopLeft(learn).dy < t.getTopLeft(p1).dy, isTrue);
  });
}
