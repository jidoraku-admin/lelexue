import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/build_page.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

void main() {
  final loaders = <String, Widget Function(Future<String> Function())>{
    'angle': (l) => AnglePracticeLoader(loadSource: l),
    'build': (l) => BuildPracticeLoader(loadSource: l),
    'fraction': (l) => FractionPracticeLoader(loadSource: l),
    'length': (l) => LengthPracticeLoader(loadSource: l),
    'occlusion': (l) => OcclusionPracticeLoader(loadSource: l),
  };
  loaders.forEach((name, make) {
    testWidgets('$name 加载中用共通 LessonScaffold 外框', (t) async {
      final c = Completer<String>();
      await t.pumpWidget(MaterialApp(home: make(() => c.future)));
      expect(find.byType(LessonScaffold), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
    testWidgets('$name 失败态用共通 LessonScaffold 外框', (t) async {
      await t.pumpWidget(
        MaterialApp(home: make(() => Future<String>.error('x'))),
      );
      await t.pump();
      expect(find.byType(LessonScaffold), findsOneWidget);
      expect(find.byKey(Key('$name-load-error')), findsOneWidget);
    });
  });
}
