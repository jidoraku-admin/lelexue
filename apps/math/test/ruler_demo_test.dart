// MA-72：学页尺子演示是真操作（放大后出现毫米刻度说明）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/ruler_demo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('放大前看厘米，放大后看毫米', (tester) async {
    var zoomed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            body: Column(
              children: [
                RulerDemo(zoomed: zoomed),
                TextButton(
                  key: const Key('t'),
                  onPressed: () => set(() => zoomed = !zoomed),
                  child: const Text('t'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('每大格是 1 厘米'), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.textContaining('每小格是 1 毫米'), findsOneWidget);
  });
}
