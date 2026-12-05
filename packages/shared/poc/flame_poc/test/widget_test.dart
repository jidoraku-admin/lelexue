import 'package:flame/game.dart';
import 'package:flame_poc/main.dart';
import 'package:flame_poc/sim.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PoC 入口渲染 GameWidget', (tester) async {
    await tester.pumpWidget(const PocApp());
    await tester.pump();
    expect(find.byType(GameWidget<ObservationGame>), findsOneWidget);
  });
}
