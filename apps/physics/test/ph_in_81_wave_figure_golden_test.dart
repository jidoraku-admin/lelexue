import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_logic.dart';
import 'package:lelexue_physics/ch02_wave_figure.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-81 ⑦（决定 0094）：第二章 Boss 引用「波形图」的题补了图，golden 里须能看到两条波形。
void main() {
  testWidgets('第二章 Boss 波形图 golden（更密 / 波峰更高）', (tester) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dense = ch02WaveFigureFor('甲、乙两个波形图中，甲的波形比乙更密。')!;
    final tall = ch02WaveFigureFor('波形图中丙与丁疏密相同，丙的波峰更高。')!;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Column(
            children: [
              Ch02WaveFigure(traces: dense),
              Ch02WaveFigure(traces: tall),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_wave_figure.png'),
    );
  });
}
