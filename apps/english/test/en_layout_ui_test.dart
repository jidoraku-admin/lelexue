import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/ui/en_content_width.dart';
import 'package:lelexue_english/ui/error_explanation_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('电脑宽屏：内容限制在版心宽度，手机不受影响', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final w in [1905.0, 360.0]) {
      tester.view.physicalSize = Size(w, 840);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EnContentWidth(
              child: SizedBox(
                key: const Key('x'),
                width: double.infinity,
                height: 40,
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const Key('x'))).width,
        w > 900 ? 900 : w,
      );
    }
  });

  testWidgets('答错讲解卡出现在屏幕下方时自动滚到可见', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ee = ErrorExplanation(
      kind: ErrorKind.values.first,
      rule: '规则',
      correctUsage: '正确用法',
      whyWrong: '错在哪里',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 900),
                ErrorExplanationCard(explanation: ee),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final r = tester.getRect(find.byKey(const Key('error-explanation-card')));
    expect(r.top, lessThan(640));
    expect(r.top, greaterThanOrEqualTo(0));
  });
}
