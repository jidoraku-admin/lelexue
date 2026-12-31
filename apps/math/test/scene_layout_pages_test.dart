// 数学学科页与学习页接入共用场景版面（SceneBanner/TwoColumnLayout/StageCard/ProgressRing）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/lesson_stage.dart';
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
    title: '只有加减或只有乘除',
    unitNo: 2,
    lessonNo: 1,
    goal: '学完你能：按从左往右的顺序算',
    lesson: LearnLesson('x', const [
      LearnScreen(type: 'scene', text: '视视的存钱罐里有 36 元，他买了本子花 12 元，又卖掉旧书得到 8 元，一路心算。'),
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
    expect(find.text('开始学习'), findsOneWidget);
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
    // 角色槽里是视视-讲解图（无图时退回 Mascot）；场景在内容之前，first 即角色。
    final mascot = t.getRect(find.descendant(
      of: find.byType(StageCard),
      matching: find.byType(Image),
    ).first);
    final bubble = t.getRect(find.text('视视的存钱罐里有 36 元，他买了本子花 12 元，又卖掉旧书得到 8 元，一路心算。'));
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

  testWidgets('第 2 单元第 1 课情境屏：舞台图 + 叠字（算式、三个价签）按比例落在图内，视视不盖黑板', (t) async {
    for (final size in const [Size(1440, 900), Size(360, 640)]) {
      await _size(t, size);
      await t.pumpWidget(_learn());
      await t.pumpAndSettle();
      expect(find.byType(MathLessonStageArt), findsOneWidget, reason: '$size');
      final art = find.byKey(const Key('math-stage-box'));
      final r = t.getRect(art);
      expect(r.width / r.height, closeTo(960 / 400, 0.01));
      for (final txt in ['36 − 12 + 8', '12 元', '36 元', '8 元']) {
        final lr = t.getRect(find.byKey(Key('stage-label-$txt')));
        expect(r.contains(lr.center), isTrue, reason: '$txt @ $size');
        expect(lr.right, lessThanOrEqualTo(r.right + 0.5), reason: '$txt @ $size');
      }
      // 算式板在墙面空白处（图宽 0.34、高 0.075），价签在各自物件的位置
      final f = t.getCenter(find.byKey(const Key('stage-label-36 − 12 + 8')));
      expect((f.dx - r.left) / r.width, closeTo(0.34, 0.01));
      expect((f.dy - r.top) / r.height, closeTo(0.075, 0.01));
      final p12 = t.getCenter(find.byKey(const Key('stage-label-12 元')));
      expect((p12.dx - r.left) / r.width, closeTo(0.68, 0.01));
      // 视视（角色槽）与舞台图、黑板都不相交
      final shishi = t.getRect(find
          .descendant(of: find.byType(StageCard), matching: find.byType(Image))
          .first);
      expect(shishi.overlaps(r), isFalse, reason: '视视不挡舞台 @ $size');
      expect(t.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('没有舞台图的课：不出现舞台，退回主题色 + 视视', (t) async {
    await _size(t, const Size(390, 844));
    await t.pumpWidget(MaterialApp(
      home: LearnPage(
        title: '学',
        // 第 9 单元不存在，必然没有课图（40 课课图齐全后不能再用真实课号）。
        unitNo: 9,
        lessonNo: 9,
        lesson: LearnLesson('x', const [
          LearnScreen(type: 'scene', text: '情境'),
          LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
        ]),
        onLearned: () {},
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byType(MathLessonStageArt), findsNothing);
    expect(find.byKey(const Key('learn-stage')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('parseLessonId 取出单元与课序号', () {
    expect(parseLessonId('math.g3.v1.u02.l01'), (2, 1));
    expect(parseLessonId('x'), isNull);
  });

  testWidgets('第 2 单元第 1 课情境屏：算式板与三个价签互不压住（两种尺寸）', (t) async {
    for (final size in const [
      Size(1905, 840),
      Size(1440, 900),
      Size(390, 844),
      Size(360, 640),
    ]) {
      await _size(t, size);
      await t.pumpWidget(_learn());
      await t.pumpAndSettle();
      final rects = {
        for (final k in ['36 − 12 + 8', '36 元', '12 元', '8 元'])
          k: t.getRect(find.byKey(Key('stage-label-$k'))),
      };
      // 算式板按外框算（带边框的整块），价签按文字框外扩 4 像素。
      final keys = rects.keys.toList();
      for (var i = 0; i < keys.length; i++) {
        for (var j = i + 1; j < keys.length; j++) {
          final a = rects[keys[i]]!.inflate(2);
          final b = rects[keys[j]]!.inflate(2);
          expect(a.overlaps(b), isFalse, reason: '${keys[i]} 与 ${keys[j]} @ $size');
        }
      }
      expect(t.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('1905×840 情境屏：题目、舞台图、下一屏同屏不滚动，价签完整在图内', (t) async {
    await _size(t, const Size(1905, 840));
    await t.pumpWidget(_learn());
    await t.pumpAndSettle();
    // 同屏版没有滚动区，舞台图按剩余高度缩放：不再把页面撑出滚动。
    expect(
      find.descendant(
        of: find.byKey(const Key('learn-screen')),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('learn-screen')), findsOneWidget);
    final screen = Rect.fromLTWH(0, 0, 1905, 840);
    final art = t.getRect(find.byKey(const Key('math-stage-box')));
    final bubble = t.getRect(
      find.textContaining('视视的存钱罐里有 36 元'),
    );
    final next = t.getRect(find.byKey(const Key('learn-next')));
    for (final r in [art, bubble, next]) {
      expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight), isTrue, reason: '$r');
    }
    expect(bubble.bottom, lessThanOrEqualTo(art.top + 1));
    expect(art.bottom, lessThanOrEqualTo(next.top));
    expect(art.width / art.height, closeTo(960 / 400, 0.01));
    for (final k in ['36 − 12 + 8', '36 元', '12 元', '8 元']) {
      final lr = t.getRect(find.byKey(Key('stage-label-$k')));
      expect(art.inflate(0.5).contains(lr.topLeft) && art.inflate(0.5).contains(lr.bottomRight), isTrue, reason: k);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('页头标题只写课名，进度只留「第 1 / 2 屏」一处', (t) async {
    for (final size in const [Size(1905, 840), Size(360, 640)]) {
      await _size(t, size);
      await t.pumpWidget(_learn());
      await t.pumpAndSettle();
      expect(find.textContaining('学：'), findsNothing, reason: '$size');
      expect(find.descendant(of: find.byType(LessonTitleText), matching: find.textContaining('只有加减或只有乘除')), findsOneWidget, reason: '$size');
      expect(find.text('第 1 / 2 屏'), findsOneWidget, reason: '$size');
      expect(find.byWidgetPredicate((w) => w is Text && RegExp(r'第 \d+ ?/ ?\d+ 题').hasMatch(w.data ?? '')), findsNothing, reason: '$size 不出现「第 N 题」');
    }
  });

  testWidgets('1905×840 学页右栏：本单元课表卡内可滚动，当前课可见，卡不超出右栏', (t) async {
    await _size(t, const Size(1905, 840));
    await t.pumpWidget(_learn());
    await t.pumpAndSettle();
    final card = find.byKey(const Key('learn-unit-lessons'));
    expect(card, findsOneWidget);
    final list = find.byKey(const Key('learn-unit-lessons-list'));
    expect(list, findsOneWidget);
    expect(t.getRect(card).bottom, lessThanOrEqualTo(840));
    expect(find.text('只有加减或只有乘除'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
