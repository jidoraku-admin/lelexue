// MA-106：条块、角卡、分块、凑十四个玩法走到结算页，能看到乐乐、星级。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final cases = <String, Widget>{
    'length': const LengthPracticePage(items: []),
    'angle': const AnglePracticePage(items: []),
    'fraction': const FractionPracticePage(items: []),
    'sum-pick': const SumPickPracticePage(items: [], playSound: false),
  };
  cases.forEach((prefix, page) {
    testWidgets('$prefix 走到结算页能看到乐乐、星级', (t) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      expect(find.byKey(Key('$prefix-rest')), findsOneWidget);
      expect(find.byKey(Key('$prefix-summary')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
    });
  });
}
