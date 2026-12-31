import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/knowledge_album_page.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const a = KnowledgeCard(lessonNumber: 1, keyPoints: ['要点甲'], learned: true);
  const b = KnowledgeCard(lessonNumber: 2, keyPoints: ['要点乙'], learned: false);

  test('集卡计数与集齐判定', () {
    expect(knowledgeCardsCollected([a, b]), 1);
    expect(knowledgeAlbumComplete([a, b]), isFalse);
    expect(knowledgeAlbumComplete([a]), isTrue);
    expect(knowledgeAlbumComplete(const []), isFalse);
  });

  testWidgets('卡册页：已学显示要点，未学显示提示', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: KnowledgeAlbumPage(unitTitle: 'Unit 1', cards: [a, b]),
      ),
    );
    expect(find.text('已集 1/2 张'), findsOneWidget);
    expect(find.text('• 要点甲'), findsOneWidget);
    expect(find.text('• 要点乙'), findsNothing);
    expect(find.text('学完本课点亮这张卡'), findsOneWidget);
    expect(find.byKey(const Key('album-complete')), findsNothing);
  });

  testWidgets('课页：学完一课后卡册计数加一，可打开卡册', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final album = find.byKey(const ValueKey<String>('open-knowledge-album'));
    expect(album, findsOneWidget);
    expect(find.text('卡册 0/3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('next-1')));
    await tester.pumpAndSettle();
    // EN-T-322：从头学先出讲解页，点「学会了」再进分屏学习。
    await tester.ensureVisible(find.text('学会了'));
    await tester.pump();
    await tester.tap(find.text('学会了'));
    await tester.pumpAndSettle();
    expect(find.byType(LearnFlowPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-skip')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('learn-complete')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('learn-complete')));
    await tester.pumpAndSettle();
    await tester.pageBack(); // 从课页回单元页，卡册 chip 在课后
    await tester.pumpAndSettle();
    expect(find.text('卡册 1/3'), findsOneWidget);
    await tester.tap(album);
    await tester.pumpAndSettle();
    expect(find.byType(KnowledgeAlbumPage), findsOneWidget);
    expect(find.text('已集 1/3 张'), findsOneWidget);
  });
}
