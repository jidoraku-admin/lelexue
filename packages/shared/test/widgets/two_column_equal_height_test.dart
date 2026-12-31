import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('TwoColumnLayout equalHeight：宽屏两栏同高、底边对齐', (t) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TwoColumnLayout(
            equalHeight: true,
            main: const SceneBanner(key: Key('m'), title: '早上好', minHeight: 100),
            side: const GrowthCard(
                key: Key('s'), stars: 3, learnedLessons: 2, masteredPoints: 1),
          ),
        ),
      ),
    ));
    final m = t.getRect(find.byKey(const Key('m')));
    final s = t.getRect(find.byKey(const Key('s')));
    expect(m.height, s.height);
    expect(m.bottom, s.bottom);
    expect(find.text('已完成'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('GrowthCard 窄屏紧凑版：「已掌握」一行', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
          body: SizedBox(
              width: 340,
              child: GrowthCard(
                  compact: true, stars: 3, learnedLessons: 2, masteredPoints: 1))),
    ));
    expect(find.text('已掌握'), findsOneWidget);
  });
}
