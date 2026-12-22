import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/asset_paths.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

// CH-75：课内「听写」入口（设计第 1.1 节）：本课「学」后出现，字源只含会写字，不进课步骤。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

UnitLearn _learn() =>
    UnitLearn.fromJson(_json('$testVolumeDir/chinese-learn-unit1.json'));

Widget _app({bool unlockAll = false}) => MaterialApp(
  home: ChineseEntry(
    tocLoader: testTocLoader,
    userId: UserId('u-dict'),
    onExit: () {},
    loader: () async =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit1.json')),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    unlockAll: unlockAll,
    unitLearnLoader: (_) async => _learn(),
  ),
);

void main() {
  test('writeChars 只含会写字，且都有生字卡；听写不进课步骤', () {
    final docs = _json(
      '$testDocsDataDir/chinese-$defaultChineseVolume-unit-chars.json',
    );
    final lessons = ((docs['units'] as List).first['lessons'] as List)
        .cast<Map<String, dynamic>>();
    for (final l in _learn().lessons) {
      final grid =
          (lessons.firstWhere((x) => x['lesson'] == l.lesson)['writeGrid']
                      as List? ??
                  const [])
              .cast<String>();
      expect(
        l.writeChars.every(grid.contains),
        isTrue,
        reason: '第 ${l.lesson} 课',
      );
      expect(l.writeChars.every(l.charCards.containsKey), isTrue);
    }
    expect(_learn().forLesson(1)!.writeChars, isNotEmpty);
    expect(_learn().forLesson(3)!.writeChars, isEmpty);
    expect(chineseLessonSteps, isNot(contains('dictation')));
  });

  testWidgets('未学不出现', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('minor-notice-dismiss')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('step-dictation')), findsNothing);
  });

  testWidgets('全部解锁时出现，点开进听写页', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-dictation')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-dictation')));
    await t.pumpAndSettle();
    expect(find.byType(DictationPage), findsOneWidget);
  });

  testWidgets('单元页：未学不出现；全部解锁时出现并进听写页', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-dictation')), findsNothing);

    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('unit-dictation')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('unit-dictation')));
    await t.pumpAndSettle();
    expect(find.byType(DictationPage), findsOneWidget);
  });
}
