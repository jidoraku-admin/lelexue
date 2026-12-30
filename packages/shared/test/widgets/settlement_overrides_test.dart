import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _app(Widget c) => MaterialApp(
    theme: UiTokens.theme(), home: Scaffold(body: SizedBox(height: 800, child: c)));

void main() {
  testWidgets('默认：不传覆盖参数时显示星与默认标题（行为不变）', (t) async {
    await t.pumpWidget(_app(const SettlementPanel(firstTryCorrect: 6, total: 6)));
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('太棒了！'), findsOneWidget);
  });

  testWidgets('showStars=false 不显示星，headlineOverride 换标题', (t) async {
    await t.pumpWidget(_app(const SettlementPanel(
        firstTryCorrect: 1,
        total: 2,
        showStars: false,
        headlineOverride: '这一小关完成了')));
    expect(find.byType(LxStars), findsNothing);
    expect(find.text('这一小关完成了'), findsOneWidget);
  });

  testWidgets('starsOverride 代替按正确率算出的星数', (t) async {
    await t.pumpWidget(_app(const SettlementPanel(
        firstTryCorrect: 0, total: 6, starsOverride: 3)));
    expect(find.text('太棒了！'), findsOneWidget);
  });
}
