import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/ui/first_outpost_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：首个据点点亮页 golden（决定 0094）——答对后进入统一结算页并截图。
void main() {
  testWidgets('首个据点：答对后的结算页截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FirstOutpostPage(
            questions: [
              ChooseQuestion(
                id: 'q1',
                stem: 'apple 是什么？',
                options: ['苹果', '香蕉', '橙子'],
                answerIndex: 0,
                explanation: '',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('fo-option-0')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('fo-lit')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('first_outpost_lit.png'),
    );
  });
}
