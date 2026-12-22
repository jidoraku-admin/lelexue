import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

// CH-96：单元页的教材点专练入口（形近字对比在第 4 单元，近义词替换在第 8 单元）。

Widget _app() => MaterialApp(
  home: ChineseEntry(
    tocLoader: testTocLoader,
    userId: UserId('u-point'),
    onExit: () {},
    loader: () async => ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    unlockAll: true,
  ),
);

void main() {
  testWidgets('第 1 单元没有教材点专练；第 4 单元出现形近字入口并可打开', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('minor-notice-dismiss')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('point-similar-chars-u4')), findsNothing);
    await t.tap(find.byKey(const ValueKey('unit-4')));
    await t.pumpAndSettle();
    final entry = find.byKey(const ValueKey('point-similar-chars-u4'));
    expect(entry, findsOneWidget);
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(find.textContaining('教材点专练'), findsWidgets);
  });
}
