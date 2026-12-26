import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('S-76-d：奖励提示条是 liveRegion，读屏能读到文字', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RewardToast(message: '获得 10 积分')),
    ));
    final node = tester.getSemantics(find.bySemanticsLabel('获得 10 积分'));
    expect(node.flagsCollection.isLiveRegion, isTrue);
    await tester.pump(const Duration(seconds: 4));
    handle.dispose();
  });
}
