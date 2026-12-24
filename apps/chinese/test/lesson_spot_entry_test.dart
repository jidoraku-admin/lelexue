import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/spot_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-137：文字找茬从课内「练」点得进去（数据走 rootBundle，单独成文件避免与其他入口测试互扰）。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  testWidgets('CH-137：课内「练」里能点进文字找茬', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
    ChineseUnitData unit(int n) =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
    final chain = parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-spot-u'),
          tocLoader: () async => toc,
          onExit: () {},
          loader: () async => unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => chain,
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit(n),
          unitWordChainLoader: (n) async => chain,
          storage: InMemoryProgressStorage(),
        ),
      ),
    );
    await t.pumpAndSettle();
    // 找茬数据走 rootBundle 异步读取，等真实 IO 完成。
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    final f = find.byKey(const ValueKey('lesson-spot-entry'));
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(f);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SpotPage), findsOneWidget);
  });
}
