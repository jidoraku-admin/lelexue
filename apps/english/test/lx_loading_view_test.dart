import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lx_loading_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('加载态用骨架而非转圈', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LxLoadingView())),
    );
    expect(find.byKey(const Key('lxLoadingView')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
