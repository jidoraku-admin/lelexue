import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/data/concept_animations.dart';
import 'package:lelexue_chinese/data/concept_animations.dart' as ca;
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/concept_animation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

Widget _app(Widget w) => MaterialApp(home: w);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<ConceptAnimation> conceptAnimations;
  setUpAll(() async {
    conceptAnimations = await loadConceptAnimations();
  });
  ConceptAnimation? conceptAnimationFor(String step) =>
      ca.conceptAnimationFor(conceptAnimations, step);

  test('五段脚本齐全（配对 5 镜，其余 7 镜），时长 30–60 秒，字幕停留不少于 字数÷4', () {
    expect(conceptAnimations.map((a) => a.step), [
      'match',
      'wordchain',
      'sentence',
      'transfer',
      'reading',
    ]);
    for (final a in conceptAnimations) {
      expect(a.totalSeconds, inInclusiveRange(30, 60), reason: a.step);
      expect(a.shots.length, a.step == 'match' ? 5 : 7);
      expect(a.shots.first.name, startsWith('S0'));
      expect(a.shots.last.name, startsWith('END'));
      for (final s in a.shots) {
        expect(s.seconds, greaterThanOrEqualTo(2));
        expect(
          s.seconds,
          greaterThanOrEqualTo(s.caption.length / 4),
          reason: '${a.step} ${s.name}',
        );
      }
    }
  });

  testWidgets('自动推进、暂停、跳过、重看', (tester) async {
    final a = conceptAnimationFor('match')!;
    await tester.pumpWidget(_app(ConceptAnimationPage(animation: a)));
    expect(find.text(a.shots[0].caption), findsOneWidget);
    await tester.pump(Duration(seconds: a.shots[0].seconds + 1));
    expect(find.text(a.shots[1].caption), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('anim-pause')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    expect(find.text(a.shots[1].caption), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('anim-skip')));
    await tester.pump();
    expect(find.text(a.shots.last.caption), findsOneWidget);
    expect(find.byKey(const ValueKey('anim-try')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('anim-replay')));
    await tester.pump();
    expect(find.text(a.shots[0].caption), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('播放结束停在 END', (tester) async {
    final a = conceptAnimationFor('reading')!;
    await tester.pumpWidget(_app(ConceptAnimationPage(animation: a)));
    await tester.pump(Duration(seconds: a.totalSeconds + 1));
    await tester.pump();
    expect(find.text(a.shots.last.caption), findsOneWidget);
  });

  testWidgets('画面演示：不显示镜头编号与制作说明', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final a in conceptAnimations) {
      await tester.pumpWidget(_app(ConceptAnimationPage(animation: a)));
      for (var i = 0; i < a.shots.length; i++) {
        await tester.tap(find.byKey(ValueKey('anim-jump-${a.shots[i].name}')));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.textContaining('叠加'), findsNothing, reason: a.step);
        expect(find.textContaining('从左侧走入'), findsNothing);
        expect(find.textContaining(RegExp(r'S\d|END')), findsNothing);
        expect(
          find.byKey(ValueKey('anim-art-${a.shots[i].name}')),
          findsOneWidget,
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('降低动效：无淡入', (tester) async {
    final a = conceptAnimationFor('match')!;
    await tester.pumpWidget(
      _app(ConceptAnimationPage(animation: a, reduceMotion: true)),
    );
    final o = tester.widget<Opacity>(
      find.descendant(
        of: find.byKey(ValueKey('anim-scene-${a.shots[0].name}')),
        matching: find.byType(Opacity),
      ),
    );
    expect(o.opacity, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('入口可达：每个步骤都有「看动画」并能打开对应动画', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('s-anim'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => loadUnitData(1),
          animationLoader: () async => conceptAnimations,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 真实资源读取不走假时钟：给它一点真实时间，再继续排帧（题库加了知识点字段后文件更大，时序更紧）。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await tester.pumpAndSettle();
    // 六步在课页，阅读在单元页（CH-63-c）。
    await tester.tap(find.byKey(const ValueKey('lesson-1')));
    await tester.pumpAndSettle();
    for (final a in conceptAnimations) {
      if (a.step == 'reading') {
        await tester.tap(find.byKey(const ValueKey('lesson-back')));
        await tester.pumpAndSettle();
      }
      final b = find.byKey(ValueKey('anim-${a.step}'));
      // CH-181：课内只有按本课字生成的配对动画；其余步骤的动画例子是别课的字，课内隐藏。
      if (a.step != 'match' && a.step != 'reading') {
        expect(b, findsNothing, reason: a.step);
        continue;
      }
      if (a.step == 'reading') {
        // 单元阅读在单元页靠下；单元页顶部有「看故事」卡片时可能还没建出来
        // （列表懒加载）：先滚到它。
        await tester.scrollUntilVisible(
          b,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      expect(b, findsOneWidget, reason: a.step);
      await tester.tap(b);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(a.shots[0].caption), findsOneWidget, reason: a.step);
      await tester.tap(
        find.byKey(const ValueKey('lesson-close')),
      ); // CH-72：v2 外框顶栏为 ✕
      await tester.pumpAndSettle();
    }
  });

  test('CH-181：配对动画换成本课的字，不够两个字则没有', () {
    final a = matchAnimationForLesson(conceptAnimations, const [
      (id: 'x1', char: '花', pinyin: 'huā'),
      (id: 'x2', char: '草', pinyin: 'cǎo'),
    ])!;
    final all = [for (final s in a.shots) '${s.scene}${s.overlay}${s.caption}']
        .join();
    expect(all, contains('花'));
    expect(all, contains('草'));
    expect(all, isNot(contains('坡')));
    expect(all, isNot(contains('球')));
    expect(all, isNot(contains('湿')));
    expect(matchAnimationForLesson(conceptAnimations, const []), isNull);
  });

  test('CH-191：每一镜都只讲本课的字，不留第 1 课「坡」的痕迹，入场不出现「某字上」的病句', () {
    for (final pair in const [
      ('轰', 'hōng', '湿', 'shī'),
      ('假', 'jià', '臂', 'bì'),
    ]) {
      final a = matchAnimationForLesson(conceptAnimations, [
        (id: 'a', char: pair.$1, pinyin: pair.$2),
        (id: 'b', char: pair.$3, pinyin: pair.$4),
      ])!;
      final shots = [
        for (final s in a.shots) '${s.scene}${s.overlay}${s.caption}',
      ];
      final all = shots.join();
      expect(all, isNot(contains('坡')));
      expect(all, isNot(contains('pō')));
      expect(all, isNot(contains('${pair.$1}上')));
      expect(shots.first, contains(pair.$1));
      expect(shots[1], contains(pair.$1));
    }
  });

  testWidgets('CH-193：配对动画每一镜的字牌都是本课的字，不再是占位的「字」', (tester) async {
    final a = matchAnimationForLesson(conceptAnimations, const [
      (id: 'a', char: '湿', pinyin: 'shī'),
      (id: 'b', char: '笛', pinyin: 'dí'),
    ])!;
    await tester.pumpWidget(
      MaterialApp(home: ConceptAnimationPage(animation: a, reduceMotion: true)),
    );
    await tester.pump();
    for (var i = 0; i < a.shots.length; i++) {
      await tester.tap(find.byKey(ValueKey('anim-jump-${a.shots[i].name}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final art = find.byKey(ValueKey('anim-art-${a.shots[i].name}'));
      expect(
        find.descendant(of: art, matching: find.text('湿')),
        findsOneWidget,
        reason: a.shots[i].name,
      );
      expect(
        find.descendant(of: art, matching: find.text('字')),
        findsNothing,
        reason: a.shots[i].name,
      );
    }
  });
}
