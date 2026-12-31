import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:lelexue_physics/story/story_film_page.dart';
import 'package:shared/story_film/story_film_all.dart' show StoryFilm;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart';

// 物理学科页（SceneBanner + TwoColumnLayout + ProgressRing）与课页「学」（StageCard）的版面：
// 360×640 手机、1280×800、1905×840 三档。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final ch01 = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  );

  void setView(WidgetTester t, Size size) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Widget entry() => MaterialApp(
    home: buildSubjectEntry(
      expandPractice: true,
      userId: UserId('scene-layout'),
      subject: SubjectCode.physics,
      onExit: () {},
      storage: InMemoryProgressStorage(),
      unlockAll: true,
      learnTexts: Future.value(texts),
      learnData: Future.value({for (final l in ch01) l.lessonId: l}),
    ),
  );

  group('学科页', () {
    for (final size in const [
      Size(360, 640),
      Size(1280, 800),
      Size(1905, 840),
    ]) {
      final w = size.width.toInt();
      testWidgets('横幅 + 双栏 + 进度环（$w 宽）', (t) async {
        setView(t, size);
        await t.pumpWidget(entry());
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byKey(const Key('physics-banner')), findsOneWidget);
        expect(find.byType(TwoColumnLayout), findsOneWidget);
        expect(find.byType(ProgressRing), findsOneWidget);
        // 已学 N / 28 课，题量不出现在横幅上。
        expect(find.textContaining('已完成 0 / '), findsWidgets);
        expect(find.text('0/28'), findsOneWidget);
        expect(find.byKey(const Key('physics-continue')), findsOneWidget);

        final banner = t.getRect(find.byKey(const Key('physics-banner')));
        final card = t.getRect(find.byKey(const Key('physics-progress-card')));
        final list = t.getRect(find.byKey(const Key('lesson-1-1')));
        if (size.width >= 1000) {
          // 宽屏：进度卡在右、章列表在左，版心铺满（横幅宽度占窗口的 80% 以上）。
          expect(card.left, greaterThan(list.right));
          expect(card.top, lessThan(list.bottom + 400));
          expect(banner.width, greaterThanOrEqualTo(size.width * 0.8));
          expect(banner.width, lessThanOrEqualTo(1580));
        } else {
          // 手机：单列，进度卡排在列表后面，左右各 16。
          expect(banner.left, 16);
          expect(banner.right, size.width - 16);
        }
      });

      testWidgets('可点项高度 ≥ 44（$w 宽）', (t) async {
        setView(t, size);
        await t.pumpWidget(entry());
        await t.pumpAndSettle();
        final keys = <Finder>[
          find.byKey(const Key('physics-continue')),
          find.byKey(const Key('entry-album')),
          find.byKey(const Key('lesson-close')),
          find.byKey(const Key('entry-learn-1-1')),
          find.byKey(const Key('entry-learn-1-2')),
          find.byKey(const Key('lesson-1-1')),
        ];
        for (final f in keys) {
          expect(f, findsWidgets);
          final r = t.getRect(f.first);
          expect(r.height, greaterThanOrEqualTo(44), reason: '$f');
          expect(r.width, greaterThanOrEqualTo(44), reason: '$f');
        }
      });
    }

    testWidgets('学习入口只写一次状态，课名完整不拼状态', (t) async {
      setView(t, const Size(1280, 800));
      await t.pumpWidget(entry());
      await t.pumpAndSettle();
      expect(find.textContaining('已通过 1 步'), findsNothing);
      expect(find.textContaining('已通过） · ✓ 已通过'), findsNothing);
      expect(find.textContaining('已完成 0 / 4 课'), findsWidgets);
    });

    testWidgets('课卡只留主按钮，练习与闯关默认收起，点开再选', (t) async {
      setView(t, const Size(1280, 1600));
      await t.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('scene-layout'),
            subject: SubjectCode.physics,
            onExit: () {},
            storage: InMemoryProgressStorage(),
            unlockAll: true,
            learnTexts: Future.value(texts),
            learnData: Future.value({for (final l in ch01) l.lessonId: l}),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('entry-learn-1-1')), findsOneWidget);
      expect(
        find.byKey(const Key('entry-practice-toggle-1-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('entry-slice-p1')), findsNothing);
      await t.tap(find.byKey(const Key('entry-practice-toggle-1-1')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('entry-slice-p1')), findsOneWidget);
    });

    testWidgets('每节课卡用本课自己的情景图，不重复同一张章图', (t) async {
      setView(t, const Size(1280, 800));
      await t.pumpWidget(entry());
      await t.pumpAndSettle();
      expect(find.byKey(const Key('lesson-thumb-1-1')), findsOneWidget);
      expect(find.byKey(const Key('lesson-thumb-1-2')), findsOneWidget);
      // 章场景图只在章标题处出现一次。
      expect(find.byKey(const Key('chapter-thumb-1')), findsOneWidget);
    });
  });

  testWidgets('故事页：不画学练闯，放不了时有重试和本章要点', (t) async {
    setView(t, const Size(1280, 800));
    final film = StoryFilm(
      id: 'f',
      title: '赛道上的争论',
      url: '',
      duration: const Duration(seconds: 97),
    );
    await t.pumpWidget(
      MaterialApp(
        home: PhysicsStoryFilmPage(film: film, points: const ['要点甲', '要点乙']),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lesson-phase-0')), findsNothing);
    expect(find.byKey(const Key('physics-story-retry')), findsOneWidget);
    expect(find.text('• 要点甲'), findsOneWidget);
  });
}
