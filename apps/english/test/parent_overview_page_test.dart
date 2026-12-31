import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_overview.dart';
import 'package:lelexue_english/ui/parent_overview_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('显示完成情况、验收结果与补救知识点', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ParentOverviewPage(
          loader: () async => const [
            ParentOverview(
              unitTitle: 'Unit 1',
              knowledgeTotal: 5,
              knowledgeMastered: 3,
              starsEarned: 7,
              starsTotal: 15,
              acceptance: AcceptanceStatus.remediation,
              acceptanceAttempts: 1,
              weakPoints: ['问候', '颜色'],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unit 1'), findsOneWidget);
    expect(find.text('已掌握知识点 3/5'), findsOneWidget);
    expect(find.text('星星 7/15'), findsOneWidget);
    expect(find.text('验收：需要补一补后再验收'), findsOneWidget);
    expect(find.text('需要补一补：问候、颜色'), findsOneWidget);
  });

  testWidgets('加载失败显示提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ParentOverviewPage(loader: () async => throw Exception('x')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('加载失败，请稍后再试'), findsOneWidget);
  });
}
