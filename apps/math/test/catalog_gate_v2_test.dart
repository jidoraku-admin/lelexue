import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

void main() {
  testWidgets('目录加载中用共通 LessonScaffold 外框', (t) async {
    if (MathCatalogRegistry.isInstalled) return;
    await t.pumpWidget(
      const MaterialApp(home: MathCatalogGate(child: Text('ok'))),
    );
    expect(find.byType(LessonScaffold), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
