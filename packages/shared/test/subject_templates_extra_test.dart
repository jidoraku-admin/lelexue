import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('UnitPageLayout：入口标签、页脚、多个单元分组（宽屏/360）', (t) async {
    for (final w in [1280.0, 360.0]) {
      _size(t, w, 900);
      await t.pumpWidget(_host(UnitPageLayout(
        banner: const SizedBox(height: 40),
        entryLabel: '本单元的课',
        tiles: const [SizedBox(key: Key('t0'), height: 30)],
        sections: const [
          UnitPageSection(label: '第 2 单元', tiles: [
            SizedBox(key: Key('u2a'), height: 30),
            SizedBox(key: Key('u2b'), height: 30),
          ]),
          UnitPageSection(label: '第 3 单元', tiles: [SizedBox(key: Key('u3a'), height: 30)]),
        ],
        footer: const Text('页脚', key: Key('foot')),
      )));
      expect(find.byKey(const Key('unit-entry-label')), findsOneWidget, reason: '$w');
      expect(find.text('第 2 单元'), findsOneWidget);
      expect(find.text('第 3 单元'), findsOneWidget);
      expect(find.byKey(const Key('u3a')), findsOneWidget);
      expect(find.byKey(const Key('foot')), findsOneWidget);
      if (w > 900) {
        expect(find.byKey(const Key('lesson-row-s0-0')), findsOneWidget);
        expect(t.getTopLeft(find.byKey(const Key('u2a'))).dy,
            t.getTopLeft(find.byKey(const Key('u2b'))).dy);
      }
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('LessonCard titleMaxLines 超出省略；默认不限', (t) async {
    _size(t, 360, 640);
    const long = '这是一个非常非常长的课名这是一个非常非常长的课名这是一个非常非常长的课名';
    await t.pumpWidget(_host(const LessonCard(subject: 'math', title: long, titleMaxLines: 1)));
    final text = t.widget<Text>(find.text(long));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    await t.pumpWidget(_host(const LessonCard(subject: 'math', title: long)));
    expect(t.widget<Text>(find.text(long)).maxLines, isNull);
  });

  testWidgets('LessonLampRow：360 宽一行放下，点没亮的灯弹说明并回调', (t) async {
    _size(t, 360, 640);
    final taps = <String>[];
    await t.pumpWidget(_host(Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 150,
        child: LessonLampRow(
          learned: true,
          practiced: false,
          challenged: false,
          lampHints: const [null, '先把基础题答对 1 题', '先练完再闯'],
          onLampTap: (i, on) => taps.add('$i$on'),
        ),
      ),
    )));
    expect(t.takeException(), isNull);
    final tops = {
      for (final n in ['学', '练', '闯']) t.getTopLeft(find.text(n)).dy,
    };
    expect(tops.length, 1, reason: '三盏灯在同一行');
    await t.tap(find.byKey(const Key('lamp-tap-1')));
    await t.pump();
    expect(find.text('先把基础题答对 1 题'), findsOneWidget);
    expect(taps, ['1false']);
    await t.tap(find.byKey(const Key('lamp-tap-0')));
    expect(taps.last, '0true');
  });

  testWidgets('LessonLampRow 不传回调时不可点（外观同以前）', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(_host(const LessonLampRow(learned: true, practiced: true, challenged: false)));
    expect(find.byKey(const Key('lamp-tap-0')), findsNothing);
    expect(find.byKey(const Key('lamp-闯-off')), findsOneWidget);
  });

  testWidgets('LessonBottomBar：只有一个按钮、第三个回到课', (t) async {
    _size(t, 360, 640);
    var back = 0;
    SettlementAction a(String l, String k, [VoidCallback? f]) =>
        (label: l, key: Key(k), onTap: f ?? () {});
    await t.pumpWidget(_host(LessonBottomBar(reached: false, replay: a('再练一组', 'r'))));
    expect(find.text('再练一组'), findsOneWidget);
    expect(find.byType(LxButton), findsOneWidget);
    await t.pumpWidget(_host(LessonBottomBar(reached: true, forward: a('下一步', 'f'))));
    expect(find.text('下一步'), findsOneWidget);
    await t.pumpWidget(_host(LessonBottomBar(
      reached: true,
      replay: a('再玩一组', 'r'),
      forward: a('下一步', 'f'),
      backToLesson: a('回到课', 'b', () => back++),
    )));
    expect(find.byType(LxButton), findsNWidgets(2));
    await t.tap(find.text('回到课'));
    expect(back, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('SettlementLayout：note 插槽；宽屏错题 1 条时右卡随内容并上下居中', (t) async {
    _size(t, 1280, 800);
    await t.pumpWidget(_host(SizedBox(
      height: 700,
      child: SettlementLayout(
        firstTryCorrect: 5,
        total: 6,
        completed: false,
        note: const Text('还要再练：本课', key: Key('n')),
        learned: const [SettlementLearnedItem(title: '加法', explanation: '错了一道')],
      ),
    )));
    expect(find.byKey(const Key('n')), findsOneWidget);
    expect(find.byKey(const Key('settlement-note')), findsOneWidget);
    final card = t.getRect(find.byKey(const Key('settlement-learned-card')));
    expect(card.height, lessThan(300), reason: '随内容，不占满');
    final mid = card.center.dy;
    expect((mid - 400).abs(), lessThan(120), reason: '大致上下居中');
  });

  testWidgets('LessonScaffold progressTrailing 在进度条右侧；LessonStepsLayout 标题可设 key', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(MaterialApp(
      home: LessonScaffold(
        subject: 'math',
        title: '加法',
        onClose: () {},
        step: 1,
        total: 5,
        progressTrailing: const Text('跳到要点', key: Key('jump')),
        body: const SizedBox(),
      ),
    ));
    expect(find.byKey(const Key('jump')), findsOneWidget);
    expect(find.text('第 1 / 5 题'), findsOneWidget);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LessonStepsLayout(
          art: const SizedBox(height: 20),
          heading: LessonStepsLayout.headingText(
            ordinal: '第 2 课',
            title: '氧气',
            goal: '目标',
            ordinalKey: const Key('o'),
            titleKey: const Key('ti'),
            goalKey: const Key('go'),
          ),
          steps: const [],
        ),
      ),
    ));
    for (final k in ['o', 'ti', 'go']) {
      expect(find.byKey(Key(k)), findsOneWidget);
    }
  });

  testWidgets('SceneAssets.lessonOrUnit：没有课图时退回单元图，没有单元图也不抛错', (t) async {
    // 化学 28 课课图已登记（lesson_uNN_lM）；用一个没有登记的课序号验证退回单元图。
    expect(SceneAssets.lessonPath('chemistry', 1, 1), isNotNull);
    expect(SceneAssets.lessonPath('chemistry', 1, 99), isNull);
    expect(SceneAssets.lessonOrUnit('chemistry', 1, 99), isNotNull, reason: '退回单元图');
    expect(SceneAssets.lessonOrUnit('english', 99, 1), isNull);
    expect(SceneAssets.lessonOrUnit('math', 2, 1), isNotNull);
  });
}
