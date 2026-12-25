import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

void main() {
  testWidgets('题目加载失败态外框用共通 LessonScaffold', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Unit01Loader(
          unitNo: 3,
          loadSource: () async => throw StateError('x'),
        ),
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.byType(LessonScaffold), findsOneWidget);
    expect(find.textContaining('题目数据读取失败'), findsOneWidget);
  });
}
