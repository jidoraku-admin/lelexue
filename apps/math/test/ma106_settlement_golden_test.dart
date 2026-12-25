// MA-106（决定 0094）：各数学玩法结算页 golden 图——能看到乐乐、星级、下一步。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final cases = <String, Widget>{
    'find_angle': const FindAnglePracticePage(items: []),
    'fraction_ops': const FractionOpsPracticePage(items: []),
    'fraction': const FractionPracticePage(items: []),
    'geometry': const GeometryPracticePage(items: []),
    'length': const LengthPracticePage(items: []),
    'line_clear': const LineClearSeriesPage(items: []),
    'measure': const MassPracticePage(items: []),
    'net': const NetPracticePage(items: []),
    'pairing': const PairingPracticePage(items: []),
    'place_value': const PlaceValuePracticePage(items: []),
    'ruler': const RulerPracticePage(items: []),
    'sum_pick': const SumPickPracticePage(items: [], playSound: false),
    'tile': const TileSeriesPage(items: []),
    'expr': const ExprPracticePage(items: []),
  };
  cases.forEach((name, page) {
    testWidgets('$name 结算页 golden', (t) async {
      t.view.physicalSize = const Size(800, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathStepFlow(isLast: false, onNext: () {}, child: page),
          ),
        ),
      );
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma106_${name}_settlement.png'),
      );
    });
  });
}
