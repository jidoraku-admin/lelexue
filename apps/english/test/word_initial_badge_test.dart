import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_icon.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('没有合适图的词用首字圆标，不用通用图标（EN-T-408）', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: wordPicture('zebra-unknown', size: 40))),
    );
    expect(find.text('Z'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });
}
