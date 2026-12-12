import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_overview.dart';
import 'package:lelexue_english/ui/parent_overview_page.dart';
import 'package:material_ui/material_ui.dart';

const _o = ParentOverview(
  unitTitle: 'Unit 1 Hello',
  knowledgeTotal: 5,
  knowledgeMastered: 3,
  starsEarned: 7,
  starsTotal: 12,
  acceptance: AcceptanceStatus.remediation,
  acceptanceAttempts: 1,
  weakPoints: ['hello', 'hi'],
);

void main() {
  testWidgets('展示掌握、验收与补救知识点', (t) async {
    await t.pumpWidget(
      MaterialApp(home: ParentOverviewPage(loader: () async => [_o])),
    );
    await t.pumpAndSettle();
    expect(find.text('Unit 1 Hello'), findsOneWidget);
    expect(find.text('已掌握 3/5 个知识点'), findsOneWidget);
    expect(find.textContaining('需要补救后再验收'), findsOneWidget);
    expect(find.text('需要补救：hello、hi'), findsOneWidget);
  });

  testWidgets('读取失败给出提示', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ParentOverviewPage(loader: () async => throw StateError('x')),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('暂时无法读取学习情况'), findsOneWidget);
  });
}
