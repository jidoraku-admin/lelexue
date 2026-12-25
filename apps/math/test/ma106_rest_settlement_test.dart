// MA-106：其余九个玩法走到结算页，能看到乐乐、星级、下一步，点「下一步」按课流转。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final cases = <String, Widget>{
    'expr': const ExprPracticePage(items: []),
    'find-angle': const FindAnglePracticePage(items: []),
    'fops': const FractionOpsPracticePage(items: []),
    'geometry': const GeometryPracticePage(items: []),
    'measure': const MassPracticePage(items: []),
    'net': const NetPracticePage(items: []),
    'pairing': const PairingPracticePage(items: []),
    'place-value': const PlaceValuePracticePage(items: []),
    'ruler': const RulerPracticePage(items: []),
  };
  cases.forEach((prefix, page) {
    testWidgets('$prefix 走到结算页能看到乐乐、星级、下一步', (t) async {
      var next = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathStepFlow(
              isLast: false,
              onNext: () => next++,
              child: page,
            ),
          ),
        ),
      );
      expect(find.byKey(Key('$prefix-rest')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      await t.tap(find.text('下一步'));
      expect(next, 1);
    });
  });
}
