// MA-72：学页分数演示是真操作（每点一次多涂 1 份，分母不变）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/fraction_demo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('每动一次多涂 1 份，7 份后回到 1 份', (tester) async {
    var step = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            body: Column(
              children: [
                FractionDemo(step: step),
                TextButton(
                  key: const Key('t'),
                  onPressed: () => set(() => step++),
                  child: const Text('t'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('涂了 1 份，就是 1/8'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('涂了 2 份，就是 2/8'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('t')));
      await tester.pump();
    }
    expect(find.textContaining('涂了 7 份，就是 7/8'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('涂了 1 份，就是 1/8'), findsOneWidget);
  });
}
