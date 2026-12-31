// MA-300：学页与故事片页的重查修补——朗读读全内容、讲解片宽屏不挤出按钮、答错后「回到学习」可见、故事片页宽屏限宽。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/learn_speaker.dart';
import 'package:lelexue_math/units/story_film_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';

class _Speaker implements LearnSpeaker {
  final said = <String>[];
  @override
  bool get supported => true;
  @override
  void speak(String text) => said.add(text);
  @override
  void stop() {}
}

class _Fake implements StoryFilmBackend {
  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekTo(Duration p) async {}
  @override
  Duration get position => Duration.zero;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => false;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) {}
  @override
  void removeListener(void Function() l) {}
  @override
  Future<void> dispose() async {}
}

const _lesson = LearnLesson('math.g3.v1.u01.l01', [
  LearnScreen(type: 'scene', text: '情境屏文字'),
  LearnScreen(
    type: 'check',
    text: '小检查',
    check: LearnCheck(
      stem: '从上面看正方体是什么？',
      options: ['正方形', '圆形'],
      answer: 0,
      replayScreen: 0,
    ),
  ),
  LearnScreen(type: 'keypoints', text: '本课要点', keyPoints: ['要点甲', '要点乙']),
]);

// 40 课都有课图后，第一屏一律走「图下带看讲解入口」的同屏版（整屏不滚动）；
// 要验整页滚动版（讲解片卡限宽、换屏回顶）时，用一个没有课图的课号（第 9 单元）。
const _noArtId = 'math.g3.v1.u09.l01';

Widget _learn(
  _Speaker sp, {
  ExplainLesson? explain,
  LearnLesson lesson = _lesson,
}) => MaterialApp(
  home: LearnPage(
    title: '学',
    lesson: lesson,
    onLearned: () {},
    speaker: sp,
    explain: explain,
  ),
);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  for (final (w, h) in [(360.0, 640.0), (1905.0, 840.0)]) {
    testWidgets('朗读：小检查屏只读题干不读选项，要点屏读每一条（${w.toInt()}×${h.toInt()}）', (
      t,
    ) async {
      _size(t, w, h);
      final sp = _Speaker();
      await t.pumpWidget(_learn(sp));
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('learn-speaker')));
      expect(sp.said.last, contains('从上面看正方体是什么？'));
      expect(sp.said.last, isNot(contains('正方形')));
      expect(sp.said.last, isNot(contains('圆形')));
      expect(sp.said.last, isNot(contains('选项')));
      // 选对后进入要点屏
      await t.tap(find.byKey(const Key('learn-option-0')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('learn-speaker')));
      expect(sp.said.last, contains('要点甲'));
      expect(sp.said.last, contains('要点乙'));
    });

    testWidgets('答错后「回到学习」在屏内、不被底栏盖住（${w.toInt()}×${h.toInt()}）', (t) async {
      _size(t, w, h);
      await t.pumpWidget(_learn(_Speaker()));
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('learn-option-1')));
      await t.pumpAndSettle();
      final replay = t.getRect(find.byKey(const Key('learn-replay')));
      final next = t.getRect(find.byKey(const Key('learn-next')));
      expect(replay.bottom, lessThanOrEqualTo(next.top + 1));
      expect(replay.top, greaterThan(0));
    });
  }

  testWidgets('宽屏 1905×840：讲解片卡限宽，播放控件不再被撑到很远处', (t) async {
    _size(t, 1905, 840);
    final manifest = ExplainManifest.tryFromJson(
      jsonDecode(
        File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
      ),
    )!;
    await t.pumpWidget(
      _learn(
        _Speaker(),
        explain: manifest.lessons.first,
        lesson: const LearnLesson(_noArtId, [
          LearnScreen(type: 'scene', text: '情境屏文字'),
        ]),
      ),
    );
    final box = t.getRect(find.byKey(const Key('learn-explain')));
    expect(box.width, lessThanOrEqualTo(480));
    expect(box.height, lessThan(520));
  });

  testWidgets('故事片页宽屏限宽居中：按钮不拉成整屏长条', (t) async {
    _size(t, 1905, 840);
    await t.pumpWidget(
      MaterialApp(
        home: MathStoryFilmPage(
          film: const StoryFilm(
            id: 'x',
            title: '影子城堡的入口',
            url: 'https://films.example.com/x.mp4',
            duration: Duration(seconds: 60),
          ),
          backendFactory: _Fake.new,
          onFinishedGoLesson: () {},
          onFallback: () {},
          onSkip: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    final skip = find.text('跳过');
    expect(skip, findsOneWidget);
    final bar = find.ancestor(of: skip, matching: find.byType(Row)).first;
    expect(t.getRect(bar).width, lessThanOrEqualTo(840));
  });

  testWidgets('换屏回到顶部：不带着上一屏的滚动位置', (t) async {
    _size(t, 360, 640);
    final long = LearnLesson(_noArtId, [
      LearnScreen(type: 'scene', text: List.filled(60, '很长的一屏文字。').join()),
      const LearnScreen(type: 'method', text: '第二屏开头一行'),
    ]);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: long,
          onLearned: () {},
          speaker: _Speaker(),
        ),
      ),
    );
    await t.drag(find.byKey(const Key('learn-screen')), const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    final top = t.getTopLeft(find.textContaining('第二屏开头一行')).dy;
    final head = t.getBottomLeft(find.byKey(const Key('learn-progress'))).dy;
    expect(head, greaterThan(top - 80));
    expect(top, greaterThan(100));
  });

  testWidgets('分步演示屏刚进入时不自动滚动：上面的文字不被顶出屏幕', (t) async {
    _size(t, 360, 640);
    final lesson = LearnLesson('math.g3.v1.u02.l07', const [
      LearnScreen(type: 'demo', text: '点「动一动」，在三种算式里分别标出先算的位置。'),
    ]);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: lesson,
          onLearned: () {},
          speaker: _Speaker(),
        ),
      ),
    );
    await t.pumpAndSettle();
    final sv = t.state<ScrollableState>(
      find.descendant(
        of: find.byKey(const Key('learn-screen')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(sv.position.pixels, 0);
  });

  testWidgets('宽屏 1905×840：分步演示画布限宽 560，不把「动一动」顶出屏幕', (t) async {
    _size(t, 1905, 840);
    final lesson = LearnLesson('math.g3.v1.u05.l01', const [
      LearnScreen(type: 'demo', text: '点「动一动」，看线段、射线、直线。'),
    ]);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: lesson,
          onLearned: () {},
          speaker: _Speaker(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('frames-demo')), findsOneWidget);
    final w = t.getSize(find.byKey(const Key('frames-demo'))).width;
    expect(w, lessThanOrEqualTo(560));
    final act = t.getRect(find.byKey(const Key('learn-demo-act')));
    expect(act.bottom, lessThan(840 - 70));
  });
}
