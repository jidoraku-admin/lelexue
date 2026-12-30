import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/scene_layout.dart';
import 'package:shared/widgets/mascot.dart';

Widget _wrap(Widget w, {double width = 1200}) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(child: SizedBox(width: width, child: w)),
        ),
      ),
    );

void main() {
  testWidgets('SceneBanner：无背景图只有渐变+角色+文字，宽/窄都不溢出', (tester) async {
    for (final w in [1200.0, 360.0]) {
      await tester.binding.setSurfaceSize(Size(w, 900));
      await tester.pumpWidget(_wrap(
        SceneBanner(
          title: '标题',
          subtitle: '副标题',
          colors: const [Color(0xFF087464), Color(0xFF0A7083)],
          character: const Mascot(MascotPose.hello),
          child: const Text('插槽内容'),
          action: const Text('主按钮'),
        ),
        width: w,
      ));
      expect(find.text('标题'), findsOneWidget);
      expect(find.text('副标题'), findsOneWidget);
      expect(find.text('插槽内容'), findsOneWidget);
      expect(find.text('主按钮'), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('SceneBanner：背景图槽被放入，角色不覆盖文字', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(const SceneBanner(
      title: '标题',
      background: ColoredBox(key: Key('bg'), color: Color(0xFF123456)),
      character: SizedBox(key: Key('ch'), width: 10, height: 10),
    )));
    expect(find.byKey(const Key('bg')), findsOneWidget);
    final ch = tester.getRect(find.byKey(const Key('ch')));
    final t = tester.getRect(find.text('标题'));
    expect(ch.right, lessThanOrEqualTo(t.left));
  });

  testWidgets('TwoColumnLayout：≥1000 左主右辅；<1000 右栏在上', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const m = SizedBox(key: Key('m'), height: 50);
    const s = SizedBox(key: Key('s'), height: 50);
    await tester.pumpWidget(
        _wrap(const TwoColumnLayout(main: m, side: s), width: 1100));
    expect(tester.getTopLeft(find.byKey(const Key('m'))).dx,
        lessThan(tester.getTopLeft(find.byKey(const Key('s'))).dx));
    expect(tester.getTopLeft(find.byKey(const Key('m'))).dy,
        tester.getTopLeft(find.byKey(const Key('s'))).dy);
    // 7:5
    expect(
        tester.getSize(find.byKey(const Key('m'))).width /
            tester.getSize(find.byKey(const Key('s'))).width,
        closeTo(7 / 5, 0.01));

    await tester
        .pumpWidget(_wrap(const TwoColumnLayout(main: m, side: s), width: 800));
    expect(tester.getTopLeft(find.byKey(const Key('s'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('m'))).dy));

    await tester.pumpWidget(_wrap(
        const TwoColumnLayout(main: m, side: s, sideOnTopWhenNarrow: false),
        width: 800));
    expect(tester.getTopLeft(find.byKey(const Key('m'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('s'))).dy));
  });

  testWidgets('StageCard：高度有界时内容区占下半且放大', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 600,
          height: 500,
          child: StageCard(
            bubble: '3 支笔',
            scene: const SizedBox(),
            child: const SizedBox.expand(key: Key('content')),
          ),
        ),
      ),
    ));
    expect(find.text('3 支笔'), findsOneWidget);
    final content = tester.getSize(find.byKey(const Key('content')));
    expect(content.height, greaterThan(500 * 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('StageCard：高度无界时不报错', (tester) async {
    await tester
        .pumpWidget(_wrap(const StageCard(child: Text('内容')), width: 500));
    expect(find.text('内容'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProgressRing：显示 6/40，文字在环内圈内', (tester) async {
    await tester.pumpWidget(
        _wrap(const Center(child: ProgressRing(done: 6, total: 40, size: 72))));
    expect(find.text('6/40'), findsOneWidget);
    final ring = tester.getRect(find.byType(CircularProgressIndicator));
    final text = tester.getRect(find.text('6/40'));
    expect(ring.contains(text.topLeft), isTrue);
    expect(ring.contains(text.bottomRight), isTrue);
    // 文字与环边留 ≥ 描边宽度
    expect(text.left - ring.left, greaterThan(72 * 0.11));
    expect(tester.getSemantics(find.byType(ProgressRing)).label,
        contains('6 / 40'));
  });

  testWidgets('ProgressRing：total=0 不崩', (tester) async {
    await tester.pumpWidget(_wrap(const ProgressRing(done: 0, total: 0)));
    expect(find.text('0/0'), findsOneWidget);
  });

  testWidgets('GrowthCard：三项数据与标签由调用方传入', (tester) async {
    await tester.pumpWidget(_wrap(
        const GrowthCard(stars: 38, learnedLessons: 12, masteredPoints: 5),
        width: 420));
    expect(find.text('38'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('已掌握知识点'), findsOneWidget);
    expect(find.byKey(const Key('growth-card-empty')), findsNothing);
    await tester.pumpWidget(_wrap(
        const GrowthCard(
            stars: 1,
            learnedLessons: 1,
            masteredPoints: 0,
            title: 'My growth',
            starsLabel: 'Stars',
            lessonsLabel: 'Lessons',
            masteredLabel: 'Mastered'),
        width: 420));
    expect(find.text('My growth'), findsOneWidget);
    expect(find.text('Mastered'), findsOneWidget);
  });

  testWidgets('GrowthCard：无数据显示空状态', (tester) async {
    for (final c in [
      const GrowthCard(),
      const GrowthCard(stars: 0, learnedLessons: 0, masteredPoints: 0),
    ]) {
      await tester.pumpWidget(_wrap(c, width: 420));
      expect(find.text('完成第一课，这里就会亮起来'), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
    }
  });

  testWidgets('GrowthCard：compact 空状态插画与文字同一行，更矮', (tester) async {
    await tester.pumpWidget(_wrap(const GrowthCard(), width: 360));
    final normal = tester.getSize(find.byType(GrowthCard)).height;
    await tester.pumpWidget(_wrap(const GrowthCard(compact: true), width: 360));
    expect(tester.getSize(find.byType(GrowthCard)).height, lessThan(normal));
    expect(find.text('完成第一课，这里就会亮起来'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GrowthCard：有记录时内容从顶部排起，带最近学的与今天该复习', (tester) async {
    final tapped = <String>[];
    await tester.pumpWidget(_wrap(
        GrowthCard(
          stars: 30,
          learnedLessons: 6,
          masteredPoints: 4,
          minHeight: 400,
          recent: [
            GrowthRecentItem(
                subject: 'math',
                label: '数学 · 只有加减或只有乘除',
                onTap: () => tapped.add('math')),
            GrowthRecentItem(
                subject: 'english',
                label: '英语 · Unit 1 Making friends',
                onTap: () => tapped.add('english')),
          ],
          reviewDue: 3,
        ),
        width: 640));
    final card = tester.getRect(find.byType(GrowthCard));
    final title = tester.getRect(find.text('我的成长'));
    // 标题贴着顶部（卡内边距 20 + 少量），不再被垂直居中推到中间。
    expect(title.top - card.top, lessThan(40));
    expect(find.text('最近学的'), findsOneWidget);
    expect(find.text('今天该复习 3 个'), findsOneWidget);
    await tester.tap(find.byKey(const Key('growth-recent-1')));
    expect(tapped, ['english']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GrowthCard：没有复习数据（null 或 0）不显示这一行，没有记录不显示最近学的', (tester) async {
    for (final due in [null, 0]) {
      await tester.pumpWidget(_wrap(
          GrowthCard(
              stars: 3,
              learnedLessons: 1,
              masteredPoints: 0,
              reviewDue: due),
          width: 420));
      expect(find.byKey(const Key('growth-review-due')), findsNothing);
      expect(find.text('最近学的'), findsNothing);
    }
    await tester.pumpWidget(_wrap(
        GrowthCard(
            reviewDue: 5,
            recent: [GrowthRecentItem(label: 'x', onTap: () {})]),
        width: 420));
    expect(find.byKey(const Key('growth-review-due')), findsNothing);
    expect(find.text('完成第一课，这里就会亮起来'), findsOneWidget);
  });
}
