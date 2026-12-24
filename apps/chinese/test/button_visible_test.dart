import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

// CH-131：「确认/核对/检查」类按钮不能是空胶囊。
// 语文用 LxTheme.theme()，裸 FilledButton 的底色与字色必须显式且对比足够。
void main() {
  testWidgets('裸 FilledButton 在 LxTheme 下底色与字色明确且不同', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: LxTheme.theme(),
      home: Scaffold(
        body: Center(
          child: FilledButton(onPressed: () {}, child: const Text('下一篇')),
        ),
      ),
    ));
    final style = Theme.of(t.element(find.byType(FilledButton)))
        .filledButtonTheme
        .style!;
    final states = <WidgetState>{};
    final bg = style.backgroundColor!.resolve(states)!;
    final fg = style.foregroundColor!.resolve(states)!;
    expect(bg.a, 1.0);
    expect(fg, isNot(bg));
    expect(
        (bg.computeLuminance() - fg.computeLuminance()).abs(), greaterThan(0.3));
    expect(find.text('下一篇'), findsOneWidget);
  });
}
