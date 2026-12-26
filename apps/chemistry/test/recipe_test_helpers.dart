import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 真操作配方做完最后一步后，先停在台面上看结果；点「看总结」才进结算页。
Future<void> finishIfPending(WidgetTester tester) async {
  final b = find.byKey(const Key('recipe-finish'));
  if (b.evaluate().isNotEmpty) {
    await tester.tap(b);
    await tester.pumpAndSettle();
  }
}
