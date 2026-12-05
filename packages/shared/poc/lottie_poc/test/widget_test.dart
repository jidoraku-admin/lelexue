import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:lottie_poc/main.dart';

void main() {
  testWidgets('PoC 入口页面渲染 Lottie 特效', (tester) async {
    await tester.pumpWidget(const PocApp());
    await tester.pump();
    expect(find.byType(LottieBuilder), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
