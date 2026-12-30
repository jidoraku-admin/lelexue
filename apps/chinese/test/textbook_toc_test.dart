import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show LessonStepsLayout;

// S-45-z 真人反馈（2026-12-14）：界面上的单元与课的叫法与课本目录一致；测试环境可全部解锁。

/// 册目录只在此处声明：换册只改这一行（T2、T7）。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
);

Widget _app({bool unlockAll = false, TextbookToc? toc, bool tocFail = false}) =>
    MaterialApp(
      home: ChineseEntry(
        userId: UserId('toc-test'),
        tocLoader: () async =>
            tocFail ? throw StateError('no toc') : (toc ?? _toc),
        onExit: () {},
        loader: () async => _unit(1),
        onAnswer: (_) {},
        storyLoader: (_) async => throw UnimplementedError(),
        wordChainLoader: () async => _chain(1),
        masteryLoader: () async => ChineseMastery.fromJson(
          _json('mastery-rules/chinese.json'),
          _json('mastery-rules/chinese-xp.json'),
        ),
        unitLoader: (n) async => _unit(n),
        unitWordChainLoader: (n) async => _chain(n),
        storage: InMemoryProgressStorage(),
        unlockAll: unlockAll,
      ),
    );

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));

void main() {
  test('目录数据：课次与课题和课本目录数据（chinese-g3a-unit-chars.json）一致', () {
    final units =
        (_json(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit-chars.json',
                )['units']
                as List)
            .cast<Map<String, dynamic>>();
    expect(_toc.unitNumbers, [for (final u in units) u['unit']]);
    for (final u in units) {
      final expected = [
        for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>())
          '${l['lesson']} ${l['title']}',
      ];
      final actual = [
        for (final l in _toc.lessonsOf(u['unit'] as int))
          '${l.no} ${l.title.replaceAll('（节选）', '')}',
      ];
      expect(actual, expected, reason: '第 ${u['unit']} 单元');
    }
  });

  test('目录标记：节选、略读 *、单元性质与教材目录一致（CH-97）', () {
    final lessons = [for (final u in _toc.units) ...u.lessons];
    expect(lessons.firstWhere((l) => l.no == 11).title, '宝葫芦的秘密（节选）');
    expect(
      [
        for (final l in lessons)
          if (l.skim) l.no,
      ],
      [3, 7, 9, 10, 13, 19, 26],
    );
    expect(lessons.firstWhere((l) => l.no == 3).label, '第 3 课 不懂就要问*');
    expect(_toc.unit(3)!.kind, '阅读策略单元');
    expect(_toc.unit(5)!.kind, '习作单元');
    expect(
      [
        for (final u in _toc.units)
          if (u.kind != null) u.no,
      ],
      [3, 5],
    );
  });

  test('目录结构：课次全册连续、每课有题、剧情章不重复且资源存在', () {
    var next = 1;
    final seen = <int>{};
    for (final u in _toc.units) {
      expect(u.lessons, isNotEmpty);
      for (final l in u.lessons) {
        expect(l.no, next++);
        expect(l.title, isNotEmpty);
        for (final c in l.stories) {
          expect(seen.add(c), isTrue, reason: '章 $c 重复');
          expect(
            File('$testVolumeDir/chinese-story-ch$c.json').existsSync(),
            isTrue,
          );
        }
      }
    }
    // 册元数据与册目录一致，而不是写死具体册。
    expect(testVolumeDir, endsWith('/${_toc.edition}/${_toc.volume}'));
  });

  test('目录与单元数据一致：每个单元有数据文件，课次覆盖生字数据的课次', () {
    for (final u in _toc.units) {
      final data = _unit(u.no);
      final lessonNos = {for (final l in u.lessons) l.no};
      expect(
        data.lessonNos.toSet().difference(lessonNos),
        isEmpty,
        reason: '第 ${u.no} 单元课次不在目录内',
      );
    }
  });

  test('单元与剧情叫法', () {
    expect(chineseUnitLabel(1), '第一单元');
    expect(chineseUnitLabel(8), '第八单元');
    expect(_toc.storyLabel(1), '${_toc.lessonLabel(1, 1)} · 剧情');
    expect(_toc.storyLabel(3), '${_toc.lessonLabel(1, 3)} · 剧情');
    // 单元只有一章剧情时，也写章所在那一课的课名。
    final l4 = _toc.lessonsOf(2).firstWhere((l) => l.stories.contains(4));
    expect(_toc.storyLabel(4), '${_toc.lessonLabel(2, l4.no)} · 剧情');
    final last = _toc.unitNumbers.last;
    final l10 = _toc.lessonsOf(last).firstWhere((l) => l.stories.contains(10));
    expect(_toc.storyLabel(10), '${_toc.lessonLabel(last, l10.no)} · 剧情');
  });

  testWidgets('只换数据：第二册假目录（2 个单元、册名不同）不改代码即可进入学习', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final fake = TextbookToc.fromJson(<String, dynamic>{
      'edition': 'fake',
      'volume': 'g3b',
      'editionName': '测试版',
      'volumeName': '三年级下册',
      'units': [
        {
          'unit': 1,
          'lessons': [
            {'no': 1, 'title': '假课一', 'stories': []},
          ],
        },
        {
          'unit': 2,
          'lessons': [
            {'no': 2, 'title': '假课二', 'stories': []},
          ],
        },
      ],
    });
    await t.pumpWidget(_app(toc: fake));
    await t.pumpAndSettle();
    expect(find.text('三年级下册 · 第一单元'), findsOneWidget);
    expect(find.text('第 1 课 假课一'), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-3')), findsNothing);
  });

  testWidgets('目录读取失败：显示提示，不白屏', (t) async {
    await t.pumpWidget(_app(tocFail: true));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('toc-error')), findsOneWidget);
  });

  testWidgets('入口：单元用课本叫法，单元下列出课次与课题；默认按顺序上锁', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text(chineseUnitLabel(1)), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('unit-2')),
        matching: find.byIcon(Icons.lock_rounded),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('🔒'), findsNothing);
    expect(
      find.text('${_toc.volumeName} · ${chineseUnitLabel(1)}'),
      findsOneWidget,
    );
    expect(find.text(_toc.lessonLabel(1, 1)), findsOneWidget);
    expect(find.text(_toc.lessonLabel(1, 2)), findsOneWidget);
    expect(find.text(_toc.lessonLabel(1, 3)), findsOneWidget);
    // 剧情入口放进对应课内，单元页不再重复排列（CH-64-b）。
    expect(find.text(_toc.storyLabel(1)), findsNothing);
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.text(_toc.storyLabel(1)), findsOneWidget);
    // 内容区随版心铺满（不再限 840 挤在中间）。
    expect(
      t.getSize(find.byType(LessonStepsLayout)).width,
      greaterThanOrEqualTo(840),
    );
  });

  testWidgets('测试环境全部解锁：第二单元可直接进入', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('unit-2')),
        matching: find.byIcon(Icons.lock_rounded),
      ),
      findsNothing,
    );
    await t.tap(find.byKey(const ValueKey('unit-2')));
    await t.pumpAndSettle();
    expect(
      find.text('${_toc.volumeName} · ${chineseUnitLabel(2)}'),
      findsOneWidget,
    );
    expect(find.text(_toc.lessonLabel(2, 4)), findsOneWidget);
    expect(find.text(_toc.storyLabel(4)), findsNothing);
    await t.tap(find.byKey(const ValueKey('lesson-4')));
    await t.pumpAndSettle();
    expect(find.text(_toc.storyLabel(4)), findsOneWidget);
  });
}
