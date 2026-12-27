import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/english_settlement.dart';

/// EN-T-530：做完一组进入结算页，0 星也是肯定语；没做成才保留「别灰心」。
void main() {
  Widget host({bool? completed}) => MaterialApp(
    home: completed == null
        ? EnglishSettlement(
            firstTryCorrect: 0,
            total: 5,
            learned: const [],
            onReplay: () {},
            onBack: () {},
          )
        : EnglishSettlement(
            firstTryCorrect: 0,
            total: 5,
            learned: const [],
            onReplay: () {},
            onBack: () {},
            completed: completed,
          ),
  );

  testWidgets('默认（做完一组）0 星如实写「这一关还没过，再试一次」', (tester) async {
    await tester.pumpWidget(host());
    await tester.pump();
    expect(find.text('这一关还没过，再试一次'), findsOneWidget);
    expect(find.text('别灰心，再来一次'), findsNothing);
  });

  testWidgets('completed:false 才出现「别灰心」', (tester) async {
    await tester.pumpWidget(host(completed: false));
    await tester.pump();
    expect(find.text('别灰心，再来一次'), findsOneWidget);
  });
}
