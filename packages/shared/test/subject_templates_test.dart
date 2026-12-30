import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

Widget _host(Widget child, {double w = 1280, double h = 800}) => MediaQuery(
  data: MediaQueryData(size: Size(w, h)),
  child: MaterialApp(home: Scaffold(body: child)),
);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('LessonEntryCard 显示标题、副标题、右侧文字，可点', (tester) async {
    _size(tester, 1280, 800);
    var tapped = 0;
    await tester.pumpWidget(_host(
      LessonEntryCard(
        subject: 'chemistry',
        lead: LessonEntryCard.iconBlock('chemistry', Icons.menu_book),
        title: '第 1 课 氧气',
        subtitle: '一句话目标',
        trailing: '★★',
        onTap: () => tapped++,
      ),
    ));
    expect(find.text('第 1 课 氧气'), findsOneWidget);
    expect(find.text('一句话目标'), findsOneWidget);
    expect(find.text('★★'), findsOneWidget);
    await tester.tap(find.text('第 1 课 氧气'));
    expect(tapped, 1);
  });

  testWidgets('UnitPageLayout 宽屏两列并排，手机单列课在故事前', (tester) async {
    _size(tester, 1280, 800);
    final tiles = [for (var i = 0; i < 3; i++) SizedBox(key: Key('t$i'), height: 40)];
    Widget build() => UnitPageLayout(
      banner: const SizedBox(key: Key('b'), height: 40),
      tiles: tiles,
      story: const SizedBox(key: Key('s'), height: 40),
      album: const SizedBox(key: Key('a'), height: 40),
    );
    await tester.pumpWidget(_host(build()));
    expect(find.byKey(const Key('lesson-row-0')), findsOneWidget);
    expect(find.byKey(const Key('lesson-row-1')), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('t0'))).dy,
        tester.getTopLeft(find.byKey(const Key('t1'))).dy);

    _size(tester, 360, 900);
    await tester.pumpWidget(_host(build(), w: 360, h: 900));
    expect(find.byKey(const Key('lesson-row-0')), findsNothing);
    expect(tester.getTopLeft(find.byKey(const Key('t0'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('s'))).dy));
  });

  testWidgets('LessonStepsLayout 宽屏左右分栏，手机单列', (tester) async {
    _size(tester, 1280, 800);
    Widget build() => LessonStepsLayout(
      art: LessonStepsLayout.artImage('math', null),
      heading: LessonStepsLayout.headingText(
          ordinal: '第 2 课', title: '课名', goal: '学习目标'),
      steps: const [SizedBox(key: Key('step'), height: 40)],
    );
    await tester.pumpWidget(_host(build()));
    expect(find.text('学习目标'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('step'))).dx,
        greaterThan(400));
    _size(tester, 360, 900);
    await tester.pumpWidget(_host(build(), w: 360, h: 900));
    expect(tester.getTopLeft(find.byKey(const Key('step'))).dx, lessThan(60));
  });

  testWidgets('PracticeOption：描边可点，选错 ✗、正确 ✓，手机高度 ≥ 48', (tester) async {
    _size(tester, 1280, 800);
    var n = 0;
    await tester.pumpWidget(_host(Column(children: [
      PracticeOption(subject: 'math', label: 'A', onTap: () => n++),
      const PracticeOption(
          subject: 'math',
          label: 'B',
          onTap: null,
          state: PracticeOptionState.wrong),
      const PracticeOption(
          subject: 'math',
          label: 'C',
          onTap: null,
          state: PracticeOptionState.correct,
          compact: true),
    ])));
    await tester.tap(find.text('A'));
    expect(n, 1);
    expect(find.text('✗'), findsOneWidget);
    expect(find.text('✓'), findsOneWidget);
    for (final l in ['A', 'B', 'C']) {
      final box = find.ancestor(of: find.text(l), matching: find.byType(Container)).first;
      expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('PracticePageLayout 宽屏有右栏，反馈紧跟题卡', (tester) async {
    _size(tester, 1280, 800);
    await tester.pumpWidget(_host(PracticePageLayout(
      card: (h) => PracticeQuestionCard(
        wide: true,
        stem: const Text('题干'),
        options: const Text('选项'),
        onPause: () {},
      ),
      feedback: const SizedBox(key: Key('fb'), height: 40),
      sideCards: const [PracticeSideCard(title: '本课进度', child: Text('x'))],
    )));
    expect(find.text('先到这里'), findsOneWidget);
    expect(find.text('本课进度'), findsOneWidget);
    expect(find.byKey(const Key('fb')), findsOneWidget);
  });

  testWidgets('PinnedActionBar：没到 1★ 主按钮是再练，到了是下一步', (tester) async {
    _size(tester, 1280, 800);
    SettlementAction a(String l, String k) =>
        (label: l, key: Key(k), onTap: () {});
    for (final reached in [false, true]) {
      await tester.pumpWidget(_host(PinnedActionBar(
        reached: reached,
        replay: a('再练一组', 'r'),
        forward: a('下一步', 'f'),
      )));
      final primary = reached ? 'f' : 'r';
      final other = reached ? 'r' : 'f';
      expect(find.byKey(Key(primary)), findsOneWidget);
      expect(find.byKey(Key(other)), findsOneWidget);
      // 主按钮在右边（后放），白底按钮在左边。
      expect(tester.getTopLeft(find.byKey(Key(primary))).dx,
          greaterThan(tester.getTopLeft(find.byKey(Key(other))).dx));
    }
  });

  testWidgets('SettlementLayout 宽屏右栏错题标题', (tester) async {
    _size(tester, 1280, 800);
    await tester.pumpWidget(_host(SettlementLayout(
      firstTryCorrect: 2,
      total: 6,
      learned: const [
        SettlementLearnedItem(title: '错题：1+1', explanation: '等于 2'),
      ],
    )));
    await tester.pump();
    expect(find.text('这一局的错题'), findsOneWidget);
    expect(find.byKey(const Key('settlement-learned-card')), findsOneWidget);
  });
}
