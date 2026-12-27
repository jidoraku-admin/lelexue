import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/guess_game_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('20 个问题：有玩法说明和图片卡，提问后排除卡片，有提示按钮', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: GuessGamePage(
          assetPath: 'assets/data/pep/unit3.json',
          fixedSecretIndex: 0,
        ),
      ),
    );
    for (
      var i = 0;
      i < 40 && find.byKey(const Key('guess-intro')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('guess-intro')), findsOneWidget);
    expect(find.textContaining('已问 0/4'), findsOneWidget);
    expect(find.byKey(const Key('guess-card-cat')), findsOneWidget);

    await tester.tap(find.byKey(const Key('guess-hint')));
    await tester.pump();
    expect(find.textContaining('提示：试试问'), findsOneWidget);

    await tester.tap(find.byKey(const Key('guess-q-0')));
    await tester.pump();
    expect(find.textContaining('已问 1/4'), findsOneWidget);
    expect(find.textContaining('答：'), findsOneWidget);
    expect(
      find.byKey(const Key('guess-q-0')),
      findsNothing,
      reason: '问过的问题不再出现',
    );
  });
}
