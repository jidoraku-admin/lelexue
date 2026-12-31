import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:lelexue_chinese/ui/lesson_lights.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart';

import 'volume_paths.dart';

// 语文学科页与课页（学）的场景版面：横幅 + 双栏 + 进度环；舞台卡 + 右栏。
// 宽屏 1280 / 1905 与手机 360 三档。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

Widget _app() => MaterialApp(
  home: ChineseEntry(
    userId: UserId('scene-u'),
    tocLoader: () async => _toc,
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    wordChainLoader: () async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    ),
    masteryLoader: () async => ChineseMastery.fromJson(
      _json('mastery-rules/chinese.json'),
      _json('mastery-rules/chinese-xp.json'),
    ),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
    ),
    storage: InMemoryProgressStorage(),
    unlockAll: true,
  ),
);

Future<void> _size(WidgetTester t, double w, double h) async {
  await t.binding.setSurfaceSize(Size(w, h));
  addTearDown(() => t.binding.setSurfaceSize(null));
}

void main() {
  for (final w in [1280.0, 1905.0]) {
    testWidgets('学科页 ${w.toInt()} 宽：横幅在上，左单元与课、右进度环；单元名不折行', (t) async {
      await _size(t, w, 840);
      await t.pumpWidget(_app());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(SceneBanner), findsOneWidget);
      // 共用 UnitPageLayout：横幅 → 单元条 → 课卡；完整进度卡（含进度环）排在课卡之后。
      expect(find.byKey(const ValueKey('chinese-overview')), findsOneWidget);
      // 单元名一行：单元卡里的字高小于两行高。
      final label = find.descendant(
        of: find.byKey(const ValueKey('unit-1'), skipOffstage: false),
        matching: find.textContaining(chineseUnitLabel(1), skipOffstage: false),
        skipOffstage: false,
      );
      expect(label, findsWidgets);
      expect(t.getSize(label.first).height, lessThan(40));
      // 左右空白各 ≤ 10%（1905 宽版心 1580，两侧约 160）。
      final banner = t.getRect(find.byType(SceneBanner));
      expect(banner.left / w, lessThan(0.10));
      final ring = find.byKey(const ValueKey('chinese-ring'));
      await t.scrollUntilVisible(
        ring,
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('chinese-overview')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(ring, findsOneWidget);
      // 「已完成 N / 26 课」（全册课数取自目录）。
      final total = [for (final u in _toc.unitNumbers) ..._toc.lessonsOf(u)]
          .length;
      expect(find.text('已完成 0 / $total 课'), findsWidgets);
      // 不给孩子看题量：页面上没有「题」的统计。
      expect(find.textContaining('道题'), findsNothing);
    });
  }

  testWidgets('学科页 1905 宽：单元卡铺满版心，一行排下，卡内有场景小图与进度', (t) async {
    await _size(t, 1905, 840);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final bar = t.getRect(find.byKey(const ValueKey('unit-bar')));
    final banner = t.getRect(find.byType(SceneBanner));
    expect(bar.width, closeTo(banner.width, 1), reason: '单元条与横幅同宽');
    final n = _toc.unitNumbers.length;
    final tops = {
      for (final u in _toc.unitNumbers)
        t.getTopLeft(find.byKey(ValueKey('unit-$u'))).dy.round(),
    };
    expect(tops.length, 1, reason: '$n 张卡一行排下');
    expect(find.byKey(const ValueKey('unit-scene-1')), findsOneWidget);
    expect(find.text('已完成 0 / ${_toc.lessonsOf(1).length} 课'), findsWidgets);
  });

  testWidgets('学科页 360 宽：单列，横幅、单元条、课列表依次排；进度卡在课后', (t) async {
    await _size(t, 360, 800);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final banner = t.getRect(find.byType(SceneBanner));
    final u1 = t.getRect(
      find.byKey(const ValueKey('unit-1'), skipOffstage: false),
    );
    final lesson1 = t.getRect(
      find.byKey(const ValueKey('lesson-1'), skipOffstage: false),
    );
    final ring = find.byKey(const ValueKey('chinese-ring'));
    expect(u1.top, greaterThan(banner.bottom));
    expect(lesson1.top, greaterThan(u1.bottom));
    // 4 列单元卡：360 宽也放得下「第一单元」，不折行。
    final label = find.descendant(
      of: find.byKey(const ValueKey('unit-1'), skipOffstage: false),
      matching: find.text(chineseUnitLabel(1), skipOffstage: false),
      skipOffstage: false,
    );
    expect(t.getSize(label).height, lessThan(30));
    expect(
      t
          .getSize(find.byKey(const ValueKey('unit-1'), skipOffstage: false))
          .height,
      greaterThanOrEqualTo(64),
    );
    expect(find.text('已完成 0 / ${_toc.lessonsOf(1).length} 课'), findsWidgets);
    await t.scrollUntilVisible(
      ring,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('chinese-overview')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(ring, findsOneWidget);
  });

  testWidgets('学科页：所有可点项（单元卡、课卡、三盏灯）点击区 ≥ 44 高', (t) async {
    await _size(t, 360, 800);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final keys = <Finder>[
      for (final u in _toc.unitNumbers) find.byKey(ValueKey('unit-$u')),
      for (final l in _toc.lessonsOf(1)) find.byKey(ValueKey('lesson-${l.no}')),
      find.byKey(const ValueKey('lamp-tap-学')),
      find.byKey(const ValueKey('lamp-tap-练')),
      find.byKey(const ValueKey('lamp-tap-闯')),
    ];
    for (final f in keys) {
      for (final e in f.evaluate()) {
        final box = e.renderObject! as RenderBox;
        expect(box.size.height, greaterThanOrEqualTo(44), reason: '$f');
      }
    }
    expect(find.byType(LessonLights, skipOffstage: false), findsWidgets);
  });

  testWidgets('点「开始学习」进入当前单元的下一课', (t) async {
    await _size(t, 1280, 840);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('开始学习'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('chinese-continue')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
  });

  UnitLearn learnUnit() =>
      UnitLearn.fromJson(_json('$testVolumeDir/chinese-learn-unit1.json'));

  Widget learnPage() => MaterialApp(
    home: LearnPage(lesson: learnUnit().forLesson(1)!, onComplete: () {}),
  );

  // 课页（学）用共用 LessonScaffold：进度条右侧是「跳到要点」，底栏固定在屏内。
  for (final size in [
    const Size(1280, 840),
    const Size(1905, 840),
    const Size(360, 640),
  ]) {
    testWidgets(
      '课页 ${size.width.toInt()}×${size.height.toInt()}：题、按钮同屏；「跳到要点」在进度条右侧',
      (t) async {
        await _size(t, size.width, size.height);
        await t.pumpWidget(learnPage());
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byKey(const ValueKey('learn-goal')), findsOneWidget);
        for (final k in ['learn-skip', 'learn-next']) {
          final r = t.getRect(find.byKey(ValueKey(k)));
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
          expect(r.height, greaterThanOrEqualTo(44), reason: k);
        }
        // 「跳到要点」在页头进度条行（高度在页面上半部），不在底栏。
        final skip = t.getRect(find.byKey(const ValueKey('learn-skip')));
        final next = t.getRect(find.byKey(const ValueKey('learn-next')));
        expect(skip.top, lessThan(next.top));
      },
    );
  }
}
