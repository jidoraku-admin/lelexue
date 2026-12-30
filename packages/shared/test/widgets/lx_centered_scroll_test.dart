import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _page({required double contentHeight, bool withAction = true}) =>
    MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'english',
        title: '学习',
        onClose: () {},
        body: Column(
          children: [
            Expanded(
              child: LxCenteredScroll(
                child: SizedBox(
                  key: const Key('content'),
                  height: contentHeight,
                  width: double.infinity,
                  child: const ColoredBox(color: Color(0xFFBFE3FF)),
                ),
              ),
            ),
            if (withAction)
              const SizedBox(key: Key('next'), height: 48, width: 120),
          ],
        ),
      ),
    );

void _size(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final s in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('内容少：${s.width.toInt()}×${s.height.toInt()} 垂直居中，上下空白相当',
        (tester) async {
      _size(tester, s);
      await tester.pumpWidget(_page(contentHeight: 120));
      final area = tester.getRect(find.byType(LxCenteredScroll));
      final c = tester.getRect(find.byKey(const Key('content')));
      expect(c.center.dy, closeTo(area.center.dy, 1));
      // 内容下方空白不超过可用区域的一半（居中后上下各约一半余量）
      expect(area.bottom - c.bottom, closeTo(c.top - area.top, 1));
    });
  }

  testWidgets('内容多：从顶部开始、可滚动，「下一步」位置不变', (tester) async {
    _size(tester, const Size(390, 844));
    await tester.pumpWidget(_page(contentHeight: 3000));
    final area = tester.getRect(find.byType(LxCenteredScroll));
    final c = tester.getRect(find.byKey(const Key('content')));
    expect(c.top, closeTo(area.top, 0.5));
    final nextBefore = tester.getRect(find.byKey(const Key('next')));
    await tester.drag(find.byType(LxCenteredScroll), const Offset(0, -400));
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('content'))).top,
        lessThan(area.top));
    expect(tester.getRect(find.byKey(const Key('next'))), nextBefore);
  });

  testWidgets('父级高度无界时退化为普通滚动，不报错', (tester) async {
    _size(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LxCenteredScroll(
              child: Container(key: const Key('c'), height: 100, width: 100),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('c')), findsOneWidget);
  });

  testWidgets('golden：内容少时居中（390×844）', (tester) async {
    _size(tester, const Size(390, 844));
    await tester.pumpWidget(_page(contentHeight: 160));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/lx_centered_scroll_390.png'),
    );
  });

  testWidgets('golden：内容少时居中（1280×800）', (tester) async {
    _size(tester, const Size(1280, 800));
    await tester.pumpWidget(_page(contentHeight: 160));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/lx_centered_scroll_1280.png'),
    );
  });
}
