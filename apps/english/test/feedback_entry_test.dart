import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/feedback_entry.dart';
import 'package:lelexue_english/ui/dialogue_branch_page.dart';
import 'package:lelexue_english/ui/knowledge_album_page.dart';
import 'package:lelexue_english/ui/match_clear_page.dart';
import 'package:lelexue_english/ui/recognize_game_page.dart';
import 'package:lelexue_english/ui/story_intro_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

// EN-T-390：报告问题入口挂在玩法页顶栏；位置信息正确，提交带本科模板项。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('消除配对页有入口，提交带玩法 id 与位置', (tester) async {
    final fake = FakeFeedbackClient();
    englishFeedbackClient = fake;
    addTearDown(() => englishFeedbackClient = FakeFeedbackClient());
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchClearPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const Key('feedbackButton')).evaluate().isNotEmpty) break;
    }
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:拼写')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();

    expect(fake.submitted, hasLength(1));
    final s = fake.submitted.single;
    expect(s.context.subject, 'english');
    expect(s.context.targetId, 'match_clear');
    expect(s.context.targetKind, FeedbackTargetKind.game);
    expect(s.context.hasPosition, isTrue);
    expect(s.wrongTarget, 'spelling');
  });

  testWidgets('看图选词页顶栏有入口且不挡选项', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: RecognizeGamePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final option = find.byKey(const Key('rec-option-0'));
    for (var i = 0; i < 40 && option.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(option, findsOneWidget);
  });

  testWidgets('知识卡册页顶栏有入口', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: KnowledgeAlbumPage(
          unitTitle: 'Unit 1',
          cards: [
            KnowledgeCard(
              lessonNumber: 1,
              keyPoints: ['hello'],
              learned: true,
            ),
          ],
        ),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('album-count')), findsOneWidget);
  });

  test('本科模板：发音与拼写', () {
    expect(englishFeedbackTemplates.commonErrors.map((e) => e.id), [
      'pronunciation',
      'spelling',
    ]);
  });

  testWidgets('对话分支页顶栏有入口', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: DialogueBranchPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
  });

  testWidgets('动画开场页顶栏有入口', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: StoryIntroPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('玩法页带题号时，提交的场景标识含当前题号', (tester) async {
    final fake = FakeFeedbackClient();
    englishFeedbackClient = fake;
    addTearDown(() => englishFeedbackClient = FakeFeedbackClient());
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [englishReportButton(gameId: 'word_drag', questionId: 'u1-apple')],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target:拼写')));
    await tester.tap(find.byKey(const Key('kind:答案不对')));
    await tester.tap(find.byKey(const Key('expected:我不确定')));
    await tester.pump();
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();
    expect(fake.submitted.single.context.sceneId, 'word_drag:u1-apple');
    expect(fake.submitted.single.context.targetId, 'word_drag');
  });
}
