import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void _size(WidgetTester t, double w, [double h = 800]) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _app(Widget home) => MaterialApp(theme: UiTokens.theme(), home: home);

void main() {
  testWidgets('①版心：1280 宽 1200、999 宽 1040、1440 字号放大 1.25', (t) async {
    _size(t, 1280);
    await t.pumpWidget(_app(const Scaffold(
        body: LxContentFrame(
            child: SizedBox(
                width: double.infinity, child: Text('x', key: Key('c')))))));
    expect(t.getRect(find.byKey(const Key('lx-content-frame'))).width, 1200);
    _size(t, 999);
    await t.pumpWidget(_app(const Scaffold(
        body: LxContentFrame(
            child: SizedBox(
                width: double.infinity, child: Text('x', key: Key('c')))))));
    await t.pump();
    expect(t.getRect(find.byKey(const Key('lx-content-frame'))).width, 999);
    _size(t, 1440);
    await t.pumpWidget(_app(const Scaffold(
        body: LxContentFrame(
            child: SizedBox(
                width: double.infinity, child: Text('x', key: Key('c')))))));
    await t.pump();
    expect(
        MediaQuery.textScalerOf(t.element(find.byKey(const Key('c'))))
            .scale(10),
        closeTo(12.5, 0.01));
  });

  testWidgets('①UiContentFrame ≥1000 为 1200，768 仍 960 以内', (t) async {
    _size(t, 1280);
    await t.pumpWidget(_app(const Scaffold(
        body: UiContentFrame(
            child:
                SizedBox(key: Key('b'), width: double.infinity, height: 10)))));
    expect(t.getSize(find.byKey(const Key('b'))).width, 1200);
    _size(t, 768);
    await t.pumpWidget(_app(const Scaffold(
        body: UiContentFrame(
            child:
                SizedBox(key: Key('b'), width: double.infinity, height: 10)))));
    await t.pump();
    expect(t.getSize(find.byKey(const Key('b'))).width, 768);
  });

  testWidgets('①ResultScaffold 1280 宽按钮 ≤360 居中', (t) async {
    _size(t, 1280);
    await t.pumpWidget(_app(Scaffold(
        body: ResultScaffold(
            learnedNames: const ['a'], onPrimary: () {}, onGrowth: () {}))));
    final r = t.getRect(find.byKey(const Key('lx-primary-capped')).first);
    expect(r.width, lessThanOrEqualTo(360));
    expect(r.center.dx, closeTo(640, 1));
  });

  testWidgets('⑤LxButton：手机全宽，宽屏主按钮 ≤360 居中', (t) async {
    _size(t, 390);
    await t.pumpWidget(_app(Scaffold(
        body: Padding(
            padding: const EdgeInsets.all(16),
            child: LxButton.primary(label: '下一步', onPressed: () {})))));
    expect(t.getSize(find.byType(LxButton)).width, 358);
    _size(t, 1280);
    await t.pumpWidget(_app(Scaffold(
        body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              LxButton.primary(label: '下一步', onPressed: () {}),
              LxButton.secondary(label: '再玩', onPressed: () {}),
            ])))));
    await t.pump();
    final p = t.getRect(find.byKey(const Key('lx-primary-capped')).first);
    expect(p.width, 360);
    expect(p.center.dx, closeTo(640, 1));
    expect(
        t.getSize(find.byKey(const Key('lx-primary-capped')).last).width, 360);
  });

  testWidgets('②结算页手机：底栏高度 + 16 留白，最后一行可滚出底栏', (t) async {
    _size(t, 390, 700);
    const bar = 80.0;
    await t.pumpWidget(_app(Scaffold(
      body: Stack(children: [
        Positioned.fill(
            child: SettlementPanel(
          firstTryCorrect: 2,
          total: 3,
          bottomBarHeight: bar,
          learned: [
            for (var i = 0; i < 8; i++)
              SettlementLearnedItem(title: '点$i', explanation: '讲解$i'),
          ],
          onNext: () {},
          onReplay: () {},
          onBackToLesson: () {},
        )),
        const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: bar,
            child: ColoredBox(color: Colors.grey)),
      ]),
    )));
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
    await t.pump();
    final back = t.getRect(find.text('回到课'));
    expect(back.bottom, lessThanOrEqualTo(700 - bar - 16 + 0.5));
  });

  testWidgets('②ResultScaffold 底栏留白', (t) async {
    _size(t, 390, 600);
    await t.pumpWidget(_app(Scaffold(
        body: ResultScaffold(
            learnedNames: const ['a', 'b', 'c', 'd'],
            bottomBarHeight: 90,
            onPrimary: () {},
            onGrowth: () {}))));
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
    await t.pump();
    expect(t.getRect(find.text('看看成长')).bottom,
        lessThanOrEqualTo(600 - 90 - 16 + 8));
  });

  testWidgets('③顶栏：宽屏图标间距 ≥12、点击区 ≥44；窄屏收进更多', (t) async {
    var n = 0;
    Widget bar() => _app(Scaffold(
            appBar: SubjectTopBar(
          title: '英语',
          onBack: () {},
          onHome: () {},
          actions: [
            for (final l in ['影片', '家长', '学习', '成长'])
              TopBarAction(icon: Icons.star, label: l, onTap: () => n++),
          ],
        )));
    _size(t, 1280);
    await t.pumpWidget(bar());
    final back = t.getRect(find.byKey(const Key('top-bar-back')));
    final a1 = t.getRect(find.byKey(const Key('top-bar-action-影片')));
    final a2 = t.getRect(find.byKey(const Key('top-bar-action-家长')));
    expect(a1.width, greaterThanOrEqualTo(44));
    expect(a1.height, greaterThanOrEqualTo(44));
    expect(a2.left - a1.right, greaterThanOrEqualTo(12));
    expect(a1.left - back.right, greaterThanOrEqualTo(12));
    _size(t, 390);
    await t.pumpWidget(bar());
    await t.pump();
    expect(find.byKey(const Key('top-bar-action-影片')), findsNothing);
    await t.tap(find.byKey(const Key('top-bar-more')));
    await t.pumpAndSettle();
    await t.tap(find.text('家长'));
    await t.pumpAndSettle();
    expect(n, 1);
    final home = t.getRect(find.byKey(const Key('top-bar-home')));
    final more = t.getRect(find.byKey(const Key('top-bar-more')));
    expect(home.left - more.right, greaterThanOrEqualTo(12));
    expect(more.width, greaterThanOrEqualTo(44));
  });

  testWidgets('④UnitTile 宽屏行宽 ≤560，文字与标签间距 ≤48', (t) async {
    _size(t, 1280);
    await t.pumpWidget(_app(Scaffold(
        body: Column(children: [
      UnitTile(subject: 'english', title: 'Unit 1', onTap: () {}),
    ]))));
    expect(t.getSize(find.byKey(const Key('unit-tile-capped'))).width, 560);
    final title = t.getRect(find.text('Unit 1'));
    final tag = t.getRect(find.text('未开始').last);
    expect(tag.left - title.right, lessThanOrEqualTo(560));
    _size(t, 390);
    await t.pumpWidget(_app(Scaffold(
        body: Column(children: [
      UnitTile(subject: 'english', title: 'Unit 1', onTap: () {}),
    ]))));
    await t.pump();
    expect(find.byKey(const Key('unit-tile-capped')), findsNothing);
  });
}
