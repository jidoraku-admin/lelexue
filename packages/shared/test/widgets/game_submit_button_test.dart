import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  testWidgets('宿主主题 primary 与 onPrimary 同色时，按钮仍有字色与底色', (tester) async {
    // 故意构造会让 FilledButton 变空胶囊的宿主主题。
    final hostile = ThemeData(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFFFF9800),
        onPrimary: Color(0xFFFF9800),
      ),
    );
    await tester.pumpWidget(MaterialApp(
      theme: hostile,
      home: Scaffold(
        body: GameSubmitButton(label: '检查', onPressed: () {}),
      ),
    ));
    final btn = tester.widget<FilledButton>(find.byType(FilledButton));
    final style = btn.style!;
    final bg = style.backgroundColor!.resolve(<WidgetState>{})!;
    final fg = style.foregroundColor!.resolve(<WidgetState>{})!;
    expect(bg, GameSubmitButton.background);
    expect(fg, GameSubmitButton.foreground);
    expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
    expect(find.text('检查'), findsOneWidget);
  });
}
