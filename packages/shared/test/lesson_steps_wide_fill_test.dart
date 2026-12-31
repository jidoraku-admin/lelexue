// 课页电脑版放大一档并垂直居中：5 张步骤卡的底边落在屏的下半部，不再全挤在上半屏。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('1905×840：步骤卡整体放大并居中，最后一张底边 > 600', (t) async {
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonStepsLayout(
            art: LessonStepsLayout.artImage('math', null),
            heading: LessonStepsLayout.headingText(ordinal: '第 2 课', title: '课名'),
            steps: [
              for (var i = 0; i < 5; i++)
                LessonCard(
                  key: Key('s$i'),
                  subject: 'math',
                  title: '步骤 $i',
                  subtitle: '说明',
                ),
            ],
          ),
        ),
      ),
    );
    await t.pump();
    final last = t.getBottomLeft(find.byKey(const Key('s4')));
    final first = t.getTopLeft(find.byKey(const Key('s0')));
    expect(last.dy, greaterThan(600));
    expect(first.dy, greaterThan(60));
  });

  testWidgets('360×640：手机单列不受放大影响', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonStepsLayout(
            art: LessonStepsLayout.artImage('math', null),
            heading: LessonStepsLayout.headingText(ordinal: '第 2 课', title: '课名'),
            steps: [LessonCard(key: const Key('s0'), subject: 'math', title: '步骤', subtitle: '说明')],
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('s0')), findsOneWidget);
    expect(tester(t).first.dx, lessThan(40));
  });
}

List<Offset> tester(WidgetTester t) => [t.getTopLeft(find.byKey(const Key('s0')))];
