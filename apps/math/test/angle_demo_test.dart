// MA-72：学页角演示是真操作（转动一边，依次比直角小、相等、更大）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/angle_demo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('转动角的一边，锐角、直角、钝角依次出现', (tester) async {
    var step = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            body: Column(
              children: [
                AngleDemo(step: step),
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
    expect(find.textContaining('是锐角'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('是直角'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('是钝角'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('是锐角'), findsOneWidget);
  });
}
